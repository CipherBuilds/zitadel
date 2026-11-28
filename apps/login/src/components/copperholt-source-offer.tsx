// Modified by Copperholt Ltd on 2026-11-24: every sign-in page shows a Source code footer link to this repository.

// AGPL-3.0 section 13 source offer (LIC-FIX01). LIC-NOTICE-MOVE01 (Pieter's decision of 24 Nov 2026): every page this
// modified login UI serves shows only a small "Source code" footer link to the published fork; the notice itself
// (modified ZITADEL, AGPL-3.0, where to get the source) is in our Terms of Service, section 15.
export const COPPERHOLT_SOURCE_LABEL = "Source code";
export const COPPERHOLT_SOURCE_URL = "https://github.com/cipherbuilds/zitadel";

export function CopperholtSourceOffer() {
  return (
    <footer className="flex justify-center px-4 pb-4 text-xs" data-testid="copperholt-source-offer">
      <a
        href={COPPERHOLT_SOURCE_URL}
        className="text-gray-600 underline dark:text-gray-400"
        target="_blank"
        rel="noopener noreferrer"
        data-testid="copperholt-source-link"
      >
        {COPPERHOLT_SOURCE_LABEL}
      </a>
    </footer>
  );
}
