import 'package:shelf/shelf.dart';

final contentTypeJsonHeader = {'content-type': 'application/json'};

/// Images are the only content besides JSON.
Response _responseHandler(Response response) =>
    (response.mimeType?.startsWith('image/') ?? false) ? response : response.change(headers: contentTypeJsonHeader);

final contentTypeJsonConfig = createMiddleware(responseHandler: _responseHandler);
