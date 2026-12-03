#import "RootViewController.h"

static NSString *const kHome = @"https://classroom.google.com/";
static NSString *const kLoginFmt = @"https://accounts.google.com/ServiceLogin?service=classroom&continue=%@&hl=en&flowName=WebLiteSignIn&flowEntry=ServiceLogin";

@implementation RootViewController

- (void)viewDidLoad {
	[super viewDidLoad];
	self.view.backgroundColor = [UIColor whiteColor];

	CGFloat top = ([[[UIDevice currentDevice] systemVersion] floatValue] >= 7.0) ? 20.0 : 0.0;
	CGRect b = self.view.bounds;
	self.webView = [[UIWebView alloc] initWithFrame:CGRectMake(0, top, b.size.width, b.size.height - top)];
	self.webView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.webView.delegate = self;
	self.webView.scalesPageToFit = YES;
	self.webView.keyboardDisplayRequiresUserAction = NO;
	[self.view addSubview:self.webView];

	[self loadHome];
}

- (void)loadHome {
	NSURLRequest *r = [NSURLRequest requestWithURL:[NSURL URLWithString:kHome]
	                                   cachePolicy:NSURLRequestUseProtocolCachePolicy
	                               timeoutInterval:60.0];
	[self.webView loadRequest:r];
}

- (BOOL)prefersStatusBarHidden { return NO; }
- (BOOL)shouldAutorotate { return YES; }
- (NSUInteger)supportedInterfaceOrientations { return UIInterfaceOrientationMaskAll; }

static NSString *Encode(NSString *s) {
	return (__bridge_transfer NSString *)CFURLCreateStringByAddingPercentEscapesForString(
		NULL, (__bridge CFStringRef)s, NULL, CFSTR(":/?&=+#%"), kCFStringEncodingUTF8);
}

static BOOL IsGoogleHost(NSString *host) {
	if (!host) return NO;
	NSArray *ok = @[@"google.com", @"gstatic.com", @"googleusercontent.com",
	                @"googleapis.com", @"gvt1.com", @"youtube.com", @"ggpht.com"];
	for (NSString *d in ok) {
		if ([host isEqualToString:d] || [host hasSuffix:[@"." stringByAppendingString:d]]) return YES;
	}
	return NO;
}

#pragma mark - UIWebViewDelegate

- (BOOL)webView:(UIWebView *)webView shouldStartLoadWithRequest:(NSURLRequest *)request navigationType:(UIWebViewNavigationType)navigationType {
	NSURL *url = request.URL;
	NSString *host = url.host;
	NSString *abs = url.absoluteString;

	// Send Google's sign-in to the lightweight flow that old WebKit can render.
	if ([host isEqualToString:@"accounts.google.com"] &&
	    [abs rangeOfString:@"flowName=WebLiteSignIn"].location == NSNotFound &&
	    ([url.path hasPrefix:@"/ServiceLogin"] || [url.path hasPrefix:@"/signin"] || [url.path hasPrefix:@"/v3/signin"])) {
		NSString *login = [NSString stringWithFormat:kLoginFmt, Encode(kHome)];
		[webView loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:login]]];
		return NO;
	}

	// Links to non-Google sites open in Safari instead of trapping you in the app.
	if (navigationType == UIWebViewNavigationTypeLinkClicked &&
	    host.length && !IsGoogleHost(host) &&
	    ([url.scheme isEqualToString:@"http"] || [url.scheme isEqualToString:@"https"])) {
		[[UIApplication sharedApplication] openURL:url];
		return NO;
	}
	return YES;
}

- (void)webViewDidFinishLoad:(UIWebView *)webView {
	// Kill CSS animations and transitions to cut lag on the iPad 4.
	NSString *js =
	@"(function(){var s=document.createElement('style');"
	 "s.innerHTML='*{-webkit-animation:none!important;animation:none!important;"
	 "-webkit-transition:none!important;transition:none!important;}';"
	 "(document.head||document.documentElement).appendChild(s);})();";
	[webView stringByEvaluatingJavaScriptFromString:js];
}

- (void)webView:(UIWebView *)webView didFailLoadWithError:(NSError *)error {
	if (error.code == NSURLErrorCancelled || error.code == 102) return; // redirects / frame loads
	NSString *msg = [error.localizedDescription stringByReplacingOccurrencesOfString:@"<" withString:@"&lt;"];
	NSString *html = [NSString stringWithFormat:
		@"<html><body style='font-family:-apple-system,Helvetica;text-align:center;padding-top:80px'>"
		 "<h2>Couldn't load Classroom</h2><p>%@</p>"
		 "<p><a href='%@'>Try again</a></p></body></html>", msg, kHome];
	[webView loadHTMLString:html baseURL:nil];
}

@end
