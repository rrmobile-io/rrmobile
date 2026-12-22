/// Which redirects the uploader follows when the backend answers with one
/// (specs/api/uploader.md, Redirects and cookies).
///
/// On the web the browser follows redirects itself, so only [any] applies there
/// (specs/platforms/flutter.md, Uploader, rule 9).
enum AllowedRedirects {
  /// Every redirect is followed, as rrweb's client does in a browser.
  any,

  /// A redirect is followed only to the same scheme, host and port as the address that was
  /// asked. Any other means the events were not accepted.
  sameHost,

  /// No redirect is followed: each means the events were not accepted.
  none,
}
