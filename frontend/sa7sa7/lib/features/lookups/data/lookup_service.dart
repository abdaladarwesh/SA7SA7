import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import 'models/lookup_item.dart';

/// Fetches all four reference lookup tables from the SA7SA7 backend.
class LookupService {
  const LookupService({required this._apiClient});

  final ApiClient _apiClient;

  Future<List<PriorityLookup>> fetchPriorities() async {
    final response = await _apiClient.get<List<PriorityLookup>>(
      ApiConstants.prioritiesPath,
      fromJsonT: (json) => [
        for (final item in json as List)
          PriorityLookup.fromJson(Map<String, dynamic>.from(item as Map)),
      ],
    );
    return response.data ?? const [];
  }

  Future<List<TypeLookup>> fetchTypes() async {
    final response = await _apiClient.get<List<TypeLookup>>(
      ApiConstants.typesPath,
      fromJsonT: (json) => [
        for (final item in json as List)
          TypeLookup.fromJson(Map<String, dynamic>.from(item as Map)),
      ],
    );
    return response.data ?? const [];
  }

  Future<List<StatusLookup>> fetchStatuses() async {
    final response = await _apiClient.get<List<StatusLookup>>(
      ApiConstants.statusesPath,
      fromJsonT: (json) => [
        for (final item in json as List)
          StatusLookup.fromJson(Map<String, dynamic>.from(item as Map)),
      ],
    );
    return response.data ?? const [];
  }

  Future<List<SourceLookup>> fetchSources() async {
    final response = await _apiClient.get<List<SourceLookup>>(
      ApiConstants.sourcesPath,
      fromJsonT: (json) => [
        for (final item in json as List)
          SourceLookup.fromJson(Map<String, dynamic>.from(item as Map)),
      ],
    );
    return response.data ?? const [];
  }
}
