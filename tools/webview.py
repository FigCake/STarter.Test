"""webview.py <out.apk> : only the SystemWebView out of a build of Chromium for Android on x86_64, not the whole half gigabyte. BUILD is a fixed one, so that every run tests the same."""
import io, os, sys, urllib.request, zipfile
BUILD = os.environ.get('BUILD', '1782885')
URL = 'https://commondatastorage.googleapis.com/chromium-browser-snapshots/AndroidDesktop_x64/' + BUILD + '/chrome-android-desktop.zip'

class Far(io.RawIOBase):
    def __init__(self):
        self.at, self.size = 0, int(urllib.request.urlopen(urllib.request.Request(URL, method='HEAD'), timeout=30).headers['Content-Length'])
    def seekable(self): return True
    def readable(self): return True
    def tell(self): return self.at
    def seek(self, n, how=0):
        self.at = n if how == 0 else self.at + n if how == 1 else self.size + n
        return self.at
    def readinto(self, b):
        if self.at >= self.size: return 0
        end = min(self.at + len(b), self.size) - 1
        d = urllib.request.urlopen(urllib.request.Request(URL, headers={'Range': 'bytes=%d-%d' % (self.at, end)}), timeout=60).read()
        b[:len(d)] = d; self.at += len(d)
        return len(d)

z = zipfile.ZipFile(io.BufferedReader(Far(), 16 << 20))
name = next(n for n in z.namelist() if n.endswith('/SystemWebView.apk'))
with z.open(name) as a, open(sys.argv[1], 'wb') as b:
    while d := a.read(4 << 20): b.write(d)  # the zip has a checksum, which is checked at the end of it
print('Chromium build', BUILD, z.getinfo(name).file_size, 'bytes')
