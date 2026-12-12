package edu.ntg.sa7sa7.TicketEngine.controller;

import edu.ntg.sa7sa7.SecurityModule.entity.User;
import edu.ntg.sa7sa7.SecurityModule.security.CustomUserDetails;
import edu.ntg.sa7sa7.TicketEngine.entity.Task;
import edu.ntg.sa7sa7.TicketEngine.entity.TaskPriority;
import edu.ntg.sa7sa7.TicketEngine.entity.TaskSource;
import edu.ntg.sa7sa7.TicketEngine.entity.TaskStatus;
import edu.ntg.sa7sa7.TicketEngine.entity.TaskType;
import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.data.redis.connection.RedisConnectionFactory;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;

import static org.hamcrest.Matchers.contains;
import static org.hamcrest.Matchers.containsInAnyOrder;
import static org.hamcrest.Matchers.everyItem;
import static org.hamcrest.Matchers.hasSize;
import static org.hamcrest.Matchers.not;
import static org.hamcrest.Matchers.hasItem;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.user;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Integration tests for GET /tasks (controller + TaskService + real H2 database).
 * <p>
 * Every test runs in a transaction that is rolled back, so the seed data never leaks between tests.
 * <p>
 * The JSON field names of {@code TaskPageResponse} are collected in the constants below
 * (content, page, size, total_elements, total_pages).
 */
@SpringBootTest(properties = {
        "app.h2.enabled=true",
        "app.redis.enabled=true",
        "spring.jpa.hibernate.ddl-auto=create-drop",
        "spring.autoconfigure.exclude=" +
                "org.springframework.boot.data.redis.autoconfigure.DataRedisAutoConfiguration," +
                "org.springframework.boot.data.redis.autoconfigure.DataRedisRepositoriesAutoConfiguration"
})
@AutoConfigureMockMvc
@Transactional
class TaskListTest {

    // ---- JSON field names of TaskPageResponse -------------------------------------------------
    private static final String CONTENT = "content";
    private static final String PAGE = "page";
    private static final String SIZE = "size";
    private static final String TOTAL_ELEMENTS = "total_elements";
    private static final String TOTAL_PAGES = "total_pages";

    private static final String TITLES = "$." + CONTENT + "[*].title";

    private static final LocalDateTime BASE = LocalDateTime.of(2030, 1, 1, 12, 0);

    @Autowired
    private MockMvc mockMvc;

    @PersistenceContext
    private EntityManager em;

    // Redis is not needed for the list endpoint, same approach as Sa7sa7ApplicationTests
    @MockitoBean
    private RedisConnectionFactory redisConnectionFactory;

    @MockitoBean
    private StringRedisTemplate stringRedisTemplate;

    private User alice;
    private User bob;

    private TaskStatus open, done;
    private TaskPriority low, high;
    private TaskType bug, feature;
    private TaskSource web, mail;

    /*
     * Alice's visible tasks (created asc A -> D, updated asc A -> D, due asc A -> D):
     *
     *   task   title     status  priority  type     source  created  updated  due
     *   A      Delta     open    low       bug      web     +0d      +0h      +1d
     *   B      Bravo     open    high      feature  mail    +1d      +1h      +2d
     *   C      Alpha     done    low       feature  web     +2d      +2h      +3d
     *   D      Charlie   done    high      bug      web     +3d      +3h      +4d
     *
     * Alice's soft-deleted task: F "Deleted-F" (open, low, bug, web, created +4d, updated +4h)
     * Bob's tasks (same lookups as A, newest of everything): E "OTHER-E", G "OTHER-G-deleted" (deleted)
     */
    @BeforeEach
    void seed() {
        alice = persistUser("tl-alice@example.com", "alice");
        bob = persistUser("tl-bob@example.com", "bob");

        open = persistStatus("tl-open");
        done = persistStatus("tl-done");
        low = persistPriority("tl-low");
        high = persistPriority("tl-high");
        bug = persistType("tl-bug");
        feature = persistType("tl-feature");
        web = persistSource("tl-web");
        mail = persistSource("tl-mail");

        task("Delta",   alice, open, low,  bug,     web,  0, 0,  1, false);
        task("Bravo",   alice, open, high, feature, mail, 1, 1,  2, false);
        task("Alpha",   alice, done, low,  feature, web,  2, 2,  3, false);
        task("Charlie", alice, done, high, bug,     web,  3, 3,  4, false);
        task("Deleted-F", alice, open, low, bug, web, 4, 4, 1, true);

        task("OTHER-E", bob, open, low, bug, web, 5, 10, 1, false);
        task("OTHER-G-deleted", bob, open, low, bug, web, 6, 10, 1, true);

        em.flush();
        em.clear();
    }

    // ============================================================================================
    // Defaults and caps
    // ============================================================================================

    @Test
    void defaults_pageZero_sizeTwenty_sortedByCreatedAtDesc() throws Exception {
        perform(alice)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$." + PAGE).value(0))
                .andExpect(jsonPath("$." + SIZE).value(20))
                .andExpect(jsonPath("$." + TOTAL_ELEMENTS).value(4))
                .andExpect(jsonPath("$." + TOTAL_PAGES).value(1))
                // newest first; soft-deleted Deleted-F (+4d) is the newest row but hidden by default
                .andExpect(jsonPath(TITLES, contains("Charlie", "Alpha", "Bravo", "Delta")));
    }

    @Test
    void defaults_withMoreThanTwentyRows_firstPageHasTwentyAndSecondPageTheRest() throws Exception {
        for (int i = 0; i < 21; i++) {
            task("extra-" + i, alice, open, low, bug, web, 10 + i, 0, 1, false);
        }
        em.flush();
        em.clear();

        perform(alice)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$." + PAGE).value(0))
                .andExpect(jsonPath("$." + SIZE).value(20))
                .andExpect(jsonPath("$." + TOTAL_ELEMENTS).value(25))
                .andExpect(jsonPath("$." + TOTAL_PAGES).value(2))
                .andExpect(jsonPath("$." + CONTENT, hasSize(20)))
                .andExpect(jsonPath("$." + CONTENT + "[0].title").value("extra-20"));

        perform(alice, "page", "1")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$." + PAGE).value(1))
                .andExpect(jsonPath("$." + CONTENT, hasSize(5)))
                .andExpect(jsonPath("$." + CONTENT + "[0].title").value("extra-0"));
    }

    @Test
    void size_101_returns400() throws Exception {
        perform(alice, "size", "101").andExpect(status().isBadRequest());
    }

    @Test
    void size_100_isTheMaximumAndIsAccepted() throws Exception {
        perform(alice, "size", "100")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$." + SIZE).value(100));
    }

    @Test
    void size_zero_returns400() throws Exception {
        perform(alice, "size", "0").andExpect(status().isBadRequest());
    }

    @Test
    void page_minusOne_returns400() throws Exception {
        perform(alice, "page", "-1").andExpect(status().isBadRequest());
    }

    // ============================================================================================
    // Filters: each on its own
    // ============================================================================================

    @Test
    void filter_statusId() throws Exception {
        perform(alice, "status_id", id(open))
                .andExpect(status().isOk())
                .andExpect(jsonPath(TITLES, containsInAnyOrder("Delta", "Bravo")));
    }

    @Test
    void filter_priorityId() throws Exception {
        perform(alice, "priority_id", id(low))
                .andExpect(status().isOk())
                .andExpect(jsonPath(TITLES, containsInAnyOrder("Delta", "Alpha")));
    }

    @Test
    void filter_typeId() throws Exception {
        perform(alice, "type_id", id(bug))
                .andExpect(status().isOk())
                .andExpect(jsonPath(TITLES, containsInAnyOrder("Delta", "Charlie")));
    }

    @Test
    void filter_sourceId() throws Exception {
        perform(alice, "source_id", id(web))
                .andExpect(status().isOk())
                .andExpect(jsonPath(TITLES, containsInAnyOrder("Delta", "Alpha", "Charlie")));
    }

    @Test
    void filter_dueBefore_isStrict() throws Exception {
        // C is due at exactly BASE+3d, so it must NOT be returned
        perform(alice, "due_before", BASE.plusDays(3).toString())
                .andExpect(status().isOk())
                .andExpect(jsonPath(TITLES, containsInAnyOrder("Delta", "Bravo")));
    }

    // ============================================================================================
    // Filters: two together
    // ============================================================================================

    @Test
    void filter_statusAndPriority() throws Exception {
        perform(alice, "status_id", id(open), "priority_id", id(low))
                .andExpect(status().isOk())
                .andExpect(jsonPath(TITLES, contains("Delta")));
    }

    @Test
    void filter_typeAndSource() throws Exception {
        perform(alice, "type_id", id(feature), "source_id", id(web))
                .andExpect(status().isOk())
                .andExpect(jsonPath(TITLES, contains("Alpha")));
    }

    @Test
    void filter_priorityAndDueBefore() throws Exception {
        perform(alice, "priority_id", id(low), "due_before", BASE.plusDays(3).toString())
                .andExpect(status().isOk())
                .andExpect(jsonPath(TITLES, contains("Delta")));
    }

    @Test
    void filter_twoFiltersWithNoCommonRow_returnsEmptyPage() throws Exception {
        perform(alice, "status_id", id(done), "type_id", id(feature), "source_id", id(mail))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$." + CONTENT, hasSize(0)))
                .andExpect(jsonPath("$." + TOTAL_ELEMENTS).value(0));
    }

    // ============================================================================================
    // Ownership: a task of another user never appears
    // ============================================================================================

    @Test
    void ownership_aliceNeverSeesBobsTask_withMatchingFilters() throws Exception {
        // OTHER-E has exactly the same status/priority/type/source as Alice's "Delta"
        perform(alice, "status_id", id(open), "priority_id", id(low),
                "type_id", id(bug), "source_id", id(web))
                .andExpect(status().isOk())
                .andExpect(jsonPath(TITLES, contains("Delta")))
                .andExpect(jsonPath(TITLES, everyItem(not("OTHER-E"))));
    }

    @ParameterizedTest
    @ValueSource(strings = {
            "",
            "include_deleted=true",
            "size=100",
            "sort=task_title,asc",
            "sort=created_at,desc&include_deleted=true",
            "updated_since=2000-01-01T00:00:00",
            "updated_since=2000-01-01T00:00:00&include_deleted=true",
            "due_before=2100-01-01T00:00:00"
    })
    void ownership_aliceNeverSeesBobsTasks_underAnyQuery(String query) throws Exception {
        mockMvc.perform(get("/tasks?" + query).with(user(new CustomUserDetails(alice))))
                .andExpect(status().isOk())
                .andExpect(jsonPath(TITLES, not(hasItem("OTHER-E"))))
                .andExpect(jsonPath(TITLES, not(hasItem("OTHER-G-deleted"))));
    }

    @Test
    void ownership_bobOnlySeesHisOwnTask() throws Exception {
        perform(bob)
                .andExpect(status().isOk())
                .andExpect(jsonPath(TITLES, contains("OTHER-E")))
                .andExpect(jsonPath("$." + TOTAL_ELEMENTS).value(1));
    }

    // ============================================================================================
    // Sorting
    // ============================================================================================

    @Test
    void sort_createdAtAsc() throws Exception {
        perform(alice, "sort", "created_at,asc")
                .andExpect(status().isOk())
                .andExpect(jsonPath(TITLES, contains("Delta", "Bravo", "Alpha", "Charlie")));
    }

    @Test
    void sort_taskTitleAsc() throws Exception {
        perform(alice, "sort", "task_title,asc")
                .andExpect(status().isOk())
                .andExpect(jsonPath(TITLES, contains("Alpha", "Bravo", "Charlie", "Delta")));
    }

    @Test
    void sort_taskTitleDesc_directionIsCaseInsensitive() throws Exception {
        perform(alice, "sort", "task_title,DESC")
                .andExpect(status().isOk())
                .andExpect(jsonPath(TITLES, contains("Delta", "Charlie", "Bravo", "Alpha")));
    }

    @Test
    void sort_multipleParams_areAppliedInOrder() throws Exception {
        // status (open before done, by id) asc, then created_at desc inside each group
        perform(alice, "sort", "status_id,asc", "sort", "created_at,desc")
                .andExpect(status().isOk())
                .andExpect(jsonPath(TITLES, contains("Bravo", "Delta", "Charlie", "Alpha")));
    }

    @ParameterizedTest
    @ValueSource(strings = {
            "created_at", "updated_at", "due_at", "start_date",
            "task_title", "priority_id", "status_id"
    })
    void sort_everyAllowedField_works_inBothDirections(String field) throws Exception {
        for (String direction : new String[]{"asc", "desc"}) {
            perform(alice, "sort", field + "," + direction)
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$." + CONTENT, hasSize(4)));
        }
    }

    @Test
    void sort_unknownField_returns400() throws Exception {
        perform(alice, "sort", "bogus,asc")
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.status").value(400))
                .andExpect(jsonPath("$.errorCode").value("VALIDATION_ERROR"));
    }

    @ParameterizedTest
    @ValueSource(strings = {
            "createdAt,asc",      // entity property name is not an allowed API field
            "password,asc",
            "user.id,asc",
            "created_at",         // missing direction
            "created_at,sideways",// bad direction
            "created_at,asc,x",   // too many parts
            ",asc"                // empty field
    })
    void sort_invalidValues_return400(String sort) throws Exception {
        perform(alice, "sort", sort).andExpect(status().isBadRequest());
    }

    // ============================================================================================
    // updated_since and include_deleted
    // ============================================================================================

    @Test
    void updatedSince_returnsOnlyRowsChangedAfterTheInstant_andIsStrict() throws Exception {
        // B was updated at exactly BASE+1h -> excluded; C (+2h) and D (+3h) -> included
        perform(alice, "updated_since", BASE.plusHours(1).toString())
                .andExpect(status().isOk())
                .andExpect(jsonPath(TITLES, containsInAnyOrder("Alpha", "Charlie")));
    }

    @Test
    void updatedSince_afterEveryRow_returnsNothing() throws Exception {
        perform(alice, "updated_since", BASE.plusDays(1).toString())
                .andExpect(status().isOk())
                .andExpect(jsonPath("$." + CONTENT, hasSize(0)));
    }

    @Test
    void includeDeleted_defaultHidesSoftDeletedRows() throws Exception {
        perform(alice)
                .andExpect(status().isOk())
                .andExpect(jsonPath(TITLES, not(hasItem("Deleted-F"))));

        perform(alice, "include_deleted", "false")
                .andExpect(status().isOk())
                .andExpect(jsonPath(TITLES, not(hasItem("Deleted-F"))));
    }

    @Test
    void includeDeleted_true_surfacesTheSoftDeletedRow() throws Exception {
        perform(alice, "include_deleted", "true")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$." + TOTAL_ELEMENTS).value(5))
                // newest row first (created +4d), and it is the deleted one
                .andExpect(jsonPath(TITLES, contains("Deleted-F", "Charlie", "Alpha", "Bravo", "Delta")))
                .andExpect(jsonPath("$." + CONTENT + "[0].deleted").value(true));
    }

    @Test
    void updatedSince_andIncludeDeleted_combine() throws Exception {
        String since = BASE.plusHours(2).toString();

        // without include_deleted only D (+3h); F (+4h) is deleted
        perform(alice, "updated_since", since)
                .andExpect(status().isOk())
                .andExpect(jsonPath(TITLES, contains("Charlie")));

        perform(alice, "updated_since", since, "include_deleted", "true")
                .andExpect(status().isOk())
                .andExpect(jsonPath(TITLES, contains("Deleted-F", "Charlie")));
    }

    // ============================================================================================
    // Helpers
    // ============================================================================================

    private ResultActions perform(User as, String... keyValues) throws Exception {
        MockHttpServletRequestBuilder request = get("/tasks").with(user(new CustomUserDetails(as)));
        for (int i = 0; i < keyValues.length; i += 2) {
            request.param(keyValues[i], keyValues[i + 1]);
        }
        return mockMvc.perform(request);
    }

    private static String id(Object entity) {
        if (entity instanceof TaskStatus s) return String.valueOf(s.getId());
        if (entity instanceof TaskPriority p) return String.valueOf(p.getId());
        if (entity instanceof TaskType t) return String.valueOf(t.getId());
        if (entity instanceof TaskSource s) return String.valueOf(s.getId());
        throw new IllegalArgumentException(entity.getClass().getName());
    }

    private User persistUser(String email, String name) {
        User u = User.builder().name(name).email(email).password("hashed-password").build();
        em.persist(u);
        return u;
    }

    private TaskStatus persistStatus(String name) {
        TaskStatus s = new TaskStatus();
        s.setStatus(name);
        em.persist(s);
        return s;
    }

    private TaskPriority persistPriority(String name) {
        TaskPriority p = new TaskPriority();
        p.setPriority(name);
        em.persist(p);
        return p;
    }

    private TaskType persistType(String name) {
        TaskType t = new TaskType();
        t.setType(name);
        em.persist(t);
        return t;
    }

    private TaskSource persistSource(String name) {
        TaskSource s = new TaskSource();
        s.setSource(name);
        em.persist(s);
        return s;
    }

    /**
     * Persists a task and then overwrites created_at / updated_at / due_time / is_deleted with
     * deterministic values using a native update, because @PrePersist forces now() and isDeleted=false.
     */
    private void task(String title, User owner, TaskStatus st, TaskPriority pr, TaskType ty, TaskSource so,
                      int createdDays, int updatedHours, int dueDays, boolean deleted) {
        Task t = new Task();
        t.setTitle(title);
        t.setStartTime(BASE);
        t.setDueTime(BASE.plusDays(dueDays));
        t.setUser(owner);
        t.setStatus(st);
        t.setPriority(pr);
        t.setType(ty);
        t.setSource(so);
        em.persist(t);
        em.flush();

        em.createNativeQuery("""
                        update tasks
                           set created_at = :created,
                               updated_at = :updated,
                               due_time   = :due,
                               is_deleted = :deleted
                         where id = :id
                        """)
                .setParameter("created", BASE.plusDays(createdDays))
                .setParameter("updated", BASE.plusHours(updatedHours))
                .setParameter("due", BASE.plusDays(dueDays))
                .setParameter("deleted", deleted)
                .setParameter("id", t.getId())
                .executeUpdate();
    }
}