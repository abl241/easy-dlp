"""Pasted cookies must become a cookies.txt that yt-dlp can load."""
import json
import os
import stat
import tempfile
import unittest
from pathlib import Path

from yt_dlp.cookies import YoutubeDLCookieJar

from ytdlp_app.cookies import CookieParseError, has_youtube_cookies, parse_cookies, write_cookies_file

NETSCAPE = """# Netscape HTTP Cookie File
# comment line
.youtube.com\tTRUE\t/\tTRUE\t1893456000\tSID\tabc123
#HttpOnly_.youtube.com\tTRUE\t/\tTRUE\t1893456000\t__Secure-3PSID\tsecret
www.youtube.com\tFALSE\t/\tFALSE\t0\tPREF\t
"""


class PasteCookies(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.path = Path(self.temp.name) / 'sub' / 'cookies.txt'

    def tearDown(self):
        self.temp.cleanup()

    def load(self, cookies):
        write_cookies_file(cookies, self.path)
        jar = YoutubeDLCookieJar(str(self.path))
        jar.load(ignore_discard=True, ignore_expires=True)
        return {c.name: c for c in jar}

    def test_netscape_round_trips_through_ytdlp(self):
        cookies = parse_cookies(NETSCAPE)
        self.assertEqual([c.name for c in cookies], ['SID', '__Secure-3PSID', 'PREF'])
        jar = self.load(cookies)
        self.assertEqual(jar['SID'].value, 'abc123')
        self.assertEqual(jar['__Secure-3PSID'].value, 'secret')
        self.assertEqual(jar['PREF'].domain, 'www.youtube.com')
        self.assertTrue(has_youtube_cookies(cookies))

    def test_tabs_converted_to_spaces_by_pasting(self):
        cookies = parse_cookies('.youtube.com  TRUE  /  TRUE  1893456000  SID  abc 123')
        self.assertEqual((cookies[0].name, cookies[0].value), ('SID', 'abc 123'))

    def test_json_export(self):
        data = [
            {'domain': '.youtube.com', 'hostOnly': False, 'path': '/', 'secure': True,
             'expirationDate': 1893456000.5, 'name': 'SID', 'value': 'abc', 'httpOnly': True},
            {'domain': 'www.youtube.com', 'hostOnly': True, 'name': 'PREF', 'value': 'f=1',
             'session': True},
        ]
        jar = self.load(parse_cookies(json.dumps(data)))
        self.assertEqual(jar['SID'].value, 'abc')
        self.assertEqual(jar['PREF'].value, 'f=1')
        self.assertFalse(jar['PREF'].domain_initial_dot)

    def test_file_is_private_and_replaced(self):
        write_cookies_file(parse_cookies(NETSCAPE), self.path)
        write_cookies_file(parse_cookies('.example.com\tTRUE\t/\tFALSE\t0\tA\tb'), self.path)
        self.assertNotIn('SID', self.path.read_text())
        if os.name != 'nt':
            self.assertEqual(stat.S_IMODE(self.path.stat().st_mode), 0o600)
        self.assertEqual(list(self.path.parent.iterdir()), [self.path])

    def test_rejects_text_without_cookies(self):
        for text in ('', '   ', 'hello world', '# Netscape HTTP Cookie File\n# nothing', '[]', '{not json'):
            with self.subTest(text=text), self.assertRaises(CookieParseError):
                parse_cookies(text)

    def test_non_youtube_cookies_detected(self):
        self.assertFalse(has_youtube_cookies(parse_cookies('.example.com\tTRUE\t/\tFALSE\t0\tA\tb')))


if __name__ == '__main__':
    unittest.main()
