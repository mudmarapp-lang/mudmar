import 'dart:typed_data';
import '../../../core/network/api_client.dart';
import '../../../core/pagination/page.dart';
import 'owner_models.dart';

/// No collection is fetched without a bounded PageQuery. Repositories hold no
/// data cache; views own disposable, organization-scoped paging controllers.
class OwnerRepository {
  OwnerRepository(this.api);
  final ApiClient api;

  String _organization(int id) {
    if (id < 1) throw ArgumentError.value(id, 'organization');
    return 'owner/organizations/$id';
  }

  String _place(int organization, int place) {
    if (place < 1) throw ArgumentError.value(place, 'place');
    return '${_organization(organization)}/places/$place';
  }

  Future<T> _get<T>(String path, T Function(Json) decode) async =>
      decode(jsonObject(await api.request('GET', path)));
  Future<Page<T>> _list<T>(
    String path,
    PageQuery query,
    T Function(Json) decode,
  ) async => Page.fromJson(
    await api.request('GET', path, query: query.parameters),
    decode,
  );

  Future<Page<Organization>> organizations(PageQuery query) =>
      _list('owner/organizations', query, Organization.fromJson);
  Future<OwnerAccess> access(int organization) =>
      _get('${_organization(organization)}/access', OwnerAccess.fromJson);
  Future<Page<OwnerPermission>> permissions(
    int organization,
    PageQuery query,
  ) => _list(
    '${_organization(organization)}/permissions',
    query,
    OwnerPermission.fromJson,
  );
  Future<Page<OwnerPlace>> places(int organization, PageQuery query) => _list(
    '${_organization(organization)}/places',
    query,
    OwnerPlace.fromJson,
  );
  Future<OwnerPlace> place(int organization, int place) =>
      _get(_place(organization, place), OwnerPlace.fromJson);
  Future<Page<OwnerResource>> resources(
    int organization,
    int place,
    PageQuery query,
  ) => _list(
    '${_place(organization, place)}/resources',
    query,
    OwnerResource.fromJson,
  );
  Future<OwnerResource> resource(int organization, int place, int resource) =>
      _get(
        '${_place(organization, place)}/resources/$resource',
        OwnerResource.fromJson,
      );
  Future<Page<OwnerPackage>> packages(
    int organization,
    int place,
    PageQuery query,
  ) => _list(
    '${_place(organization, place)}/packages',
    query,
    OwnerPackage.fromJson,
  );
  Future<OwnerPackage> package(int organization, int place, int package) =>
      _get(
        '${_place(organization, place)}/packages/$package',
        OwnerPackage.fromJson,
      );
  Future<Page<OwnerResource>> packageResources(
    int organization,
    int place,
    int package,
    PageQuery query,
  ) => _list(
    '${_place(organization, place)}/packages/$package/resources',
    query,
    OwnerResource.fromJson,
  );
  Future<Page<OwnerBooking>> bookings(
    int organization,
    int place,
    PageQuery query,
  ) => _list(
    '${_place(organization, place)}/bookings',
    query,
    OwnerBooking.fromJson,
  );
  Future<Page<OwnerMember>> members(int organization, PageQuery query) => _list(
    '${_organization(organization)}/users',
    query,
    OwnerMember.fromJson,
  );
  Future<OwnerMember> member(int organization, int member) => _get(
    '${_organization(organization)}/users/$member',
    OwnerMember.fromJson,
  );
  Future<Page<OwnerRole>> roles(int organization, PageQuery query) =>
      _list('${_organization(organization)}/roles', query, OwnerRole.fromJson);
  Future<OwnerRole> role(int organization, int role) =>
      _get('${_organization(organization)}/roles/$role', OwnerRole.fromJson);
  Future<Page<ReferenceItem>> categories(PageQuery query) =>
      _publicList('categories', query);
  Future<Page<ReferenceItem>> amenities(PageQuery query) =>
      _publicList('amenities', query);
  Future<Page<ReferenceItem>> _publicList(String path, PageQuery query) async =>
      Page.fromJson(
        await api.request(
          'GET',
          path,
          query: query.parameters,
          authenticated: false,
        ),
        ReferenceItem.fromJson,
      );
  Future<OwnerPlace> savePlace(
    int organization,
    Map<String, Object?> data, {
    int? place,
  }) async => OwnerPlace.fromJson(
    jsonObject(
      await api.request(
        place == null ? 'POST' : 'PATCH',
        place == null
            ? '${_organization(organization)}/places'
            : _place(organization, place),
        body: data,
      ),
    ),
  );
  Future<Page<ReferenceItem>> amenityOptions(
    int organization,
    int place,
    PageQuery query,
  ) => _list(
    '${_place(organization, place)}/amenity-options',
    query,
    ReferenceItem.fromJson,
  );
  Future<Page<ReferenceItem>> placeAmenities(
    int organization,
    int place,
    PageQuery query,
  ) => _list(
    '${_place(organization, place)}/amenities',
    query,
    ReferenceItem.fromJson,
  );
  Future<Page<PlaceHours>> hours(
    int organization,
    int place,
    PageQuery query,
  ) =>
      _list('${_place(organization, place)}/hours', query, PlaceHours.fromJson);
  Future<void> saveHours(
    int organization,
    int place,
    Map<String, Object?> data, {
    int? hour,
  }) async {
    await api.request(
      hour == null ? 'POST' : 'PATCH',
      '${_place(organization, place)}/hours${hour == null ? '' : '/$hour'}',
      body: data,
    );
  }

  Future<void> deleteHours(int organization, int place, int hour) async {
    await api.request('DELETE', '${_place(organization, place)}/hours/$hour');
  }

  Future<Page<PlacePhoto>> photos(
    int organization,
    int place,
    PageQuery query,
  ) => _list(
    '${_place(organization, place)}/images',
    query,
    PlacePhoto.fromJson,
  );
  Future<PlacePhoto> uploadPhoto(
    int organization,
    int place,
    Uint8List bytes,
    String filename,
    void Function(double) onProgress,
  ) async => PlacePhoto.fromJson(
    jsonObject(
      await api.upload(
        '${_place(organization, place)}/images',
        bytes,
        filename,
        onProgress: onProgress,
      ),
    ),
  );
  Future<void> updatePhoto(
    int organization,
    int place,
    int image,
    Map<String, Object?> data,
  ) async {
    await api.request(
      'PATCH',
      '${_place(organization, place)}/images/$image',
      body: data,
    );
  }

  Future<void> deletePhoto(int organization, int place, int image) async {
    await api.request('DELETE', '${_place(organization, place)}/images/$image');
  }

  Future<void> movePhoto(
    int organization,
    int place,
    int image,
    String direction,
  ) async {
    await api.request(
      'POST',
      '${_place(organization, place)}/images/$image/move',
      body: {'direction': direction},
    );
  }

  String photoUrl(PlacePhoto image) {
    final absolute = Uri.tryParse(image.path);
    return absolute?.scheme == 'https'
        ? image.path
        : api.config.baseUri.resolve('/storage/${image.path}').toString();
  }

  Future<Organization> organization(int organization) =>
      _get(_organization(organization), Organization.fromJson);
  Future<Organization> saveOrganization(
    Map<String, Object?> data, {
    int? organization,
  }) async => Organization.fromJson(
    jsonObject(
      await api.request(
        organization == null ? 'POST' : 'PATCH',
        organization == null
            ? 'owner/organizations'
            : _organization(organization),
        body: data,
      ),
    ),
  );
  Future<Json> billing(int organization) =>
      _get('${_organization(organization)}/billing', (json) => json);
  Future<void> saveBilling(int organization, Map<String, Object?> data) async {
    await api.request(
      'PUT',
      '${_organization(organization)}/billing',
      body: data,
    );
  }
}
