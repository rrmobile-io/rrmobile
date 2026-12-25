import 'allowed_redirects.dart';

/// The status codes of a redirect.
const Set<int> redirectCodes = <int>{301, 302, 303, 307, 308};

/// The most redirects one request follows.
const int mostRedirects = 20;

/// True when [a] and [b] have the same scheme, host and port.
bool sameOrigin(Uri a, Uri b) =>
    a.scheme.toLowerCase() == b.scheme.toLowerCase() &&
    a.host.toLowerCase() == b.host.toLowerCase() &&
    a.port == b.port;

/// Where a redirect from [from] to [location] leads, or null when it is not followed
/// (specs/api/uploader.md, Redirects and cookies, rules 1 to 3).
///
/// With `sameHost` the target must have the scheme, host and port of [from], the address that
/// was asked. A target that is not http or https is never followed.
Uri? followRedirect({
  required Uri from,
  required String? location,
  required AllowedRedirects allowed,
}) {
  if (location == null ||
      location.isEmpty ||
      allowed == AllowedRedirects.none) {
    return null;
  }
  final Uri target;
  try {
    target = from.resolve(location);
  } on FormatException {
    return null;
  }
  final String scheme = target.scheme.toLowerCase();
  if ((scheme != 'http' && scheme != 'https') || target.host.isEmpty) {
    return null;
  }
  if (allowed == AllowedRedirects.sameHost && !sameOrigin(from, target)) {
    return null;
  }
  return target;
}

/// Whether a request to [target] carries the key. Only to the scheme, host and port of [asked],
/// the address the uploader asked (specs/api/uploader.md, Redirects and cookies, rule 4).
bool carriesKey({required Uri asked, required Uri target}) =>
    sameOrigin(asked, target);

/// The method of the request that follows a redirect with [status], as a browser's `fetch`
/// does: 303, and 301 or 302 after a POST, become a GET without a body.
String methodAfterRedirect(String method, int status) {
  if (status == 303 && method != 'GET' && method != 'HEAD') return 'GET';
  if ((status == 301 || status == 302) && method == 'POST') return 'GET';
  return method;
}
