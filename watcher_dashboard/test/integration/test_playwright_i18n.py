#    Licensed under the Apache License, Version 2.0 (the "License"); you may
#    not use this file except in compliance with the License. You may obtain
#    a copy of the License at
#
#         http://www.apache.org/licenses/LICENSE-2.0
#
#    Unless required by applicable law or agreed to in writing, software
#    distributed under the License is distributed on an "AS IS" BASIS,
#    WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
#    See the License for the specific language governing permissions and
#    limitations under the License.

"""Playwright integration tests for non-English languages (i18n).

Tests in this module are tagged ``i18n`` and are run selectively by the
``integration-playwright-i18n`` tox environment and its Zuul job, which
deploy devstack with a non-English language enabled through
``WATCHER_DASHBOARD_LANGUAGE``. The same variable selects the language
under test here (see ``playwright_config.get_language``).
"""

from django import test

from watcher_dashboard.test.integration import playwright_base
from watcher_dashboard.test.integration import playwright_config as config


@test.tag('integration', 'i18n')
class I18nTests(playwright_base.PlaywrightTestCase):
    """Integration tests for the dashboard in non-English languages."""

    def test_audits_page_loads_in_non_english_language(self):
        """LP #2167806: Audits page in a non-English language must not 500."""
        language = config.get_language()
        audits_url = f"{self.dashboard_url}/admin/audits/"
        try:
            self.pw_fixture.context.clear_cookies(name="horizon_language")
            self.pw_fixture.context.add_cookies(
                [
                    {
                        "name": "horizon_language",
                        "value": language,
                        "url": audits_url,
                    }
                ]
            )
            response = self.page.goto(audits_url)
            self.assertIsNotNone(response)
            self.assertEqual(200, response.status)
            self.assertEqual(
                language, response.header_value("content-language")
            )
            self.expect(self.page.locator("table#audits")).to_be_visible()
        finally:
            self.take_screenshot(f"audits_page_in_{language}")
