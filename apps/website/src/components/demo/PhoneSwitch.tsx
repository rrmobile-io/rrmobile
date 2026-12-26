import { useCallback, useState } from "react";

import { appHasPhoneDemo, appSlug } from "../../lib/demos.ts";
import type {
  AppFlavor,
  PhoneApp,
  PhoneOs,
  Platform,
} from "../../site.config.ts";
import { AppTabs } from "./AppTabs.tsx";
import { FLAVOR_NAME, OS_NAME, OS_TAB, makerName } from "./names.ts";
import { PhoneDemo } from "./PhoneDemo.tsx";
import { PlannedDemo } from "./PlannedDemo.tsx";

/**
 * A platform with more than one example app: small switches above the chosen app's demo, one between its
 * apps (React Native or Expo) when it has more than one, and one between Android and iOS. Switching
 * apps keeps the phone. An app with no demo yet says it is on its way. The switches do not switch while a
 * demo is starting or recording, and switching ends the other app's demo, as switching platforms does.
 */
export function PhoneSwitch({
  platform,
  apps,
  first: named,
  onBusy,
  onApp,
  onWebDemo,
}: {
  platform: Platform;
  apps: PhoneApp[];
  /** The app to open with, by its slug, when the page's address named one: it opens even with no demo yet. */
  first?: string;
  onBusy: (busy: boolean) => void;
  /** The visitor switched to another app, named by its slug. */
  onApp: (app: string) => void;
  onWebDemo: () => void;
}) {
  const flavors = [...new Set(apps.map((each) => each.flavor ?? "bare"))];
  const [choice, setChoice] = useState(() => {
    const first =
      apps.find((each) => appSlug(each) === named) ??
      apps.find(appHasPhoneDemo) ??
      apps[0];
    return { flavor: first?.flavor ?? "bare", os: first?.os ?? "android" } as {
      flavor: AppFlavor;
      os: PhoneOs;
    };
  });
  const [busy, setBusy] = useState(false);
  const flavorOf = (each: PhoneApp) => each.flavor ?? "bare";
  // The app of a choice: a flavor with no app for the phone gives its first.
  const appOf = (of: { flavor: AppFlavor; os: PhoneOs }) => {
    const sameFlavor = apps.filter((each) => flavorOf(each) === of.flavor);
    return (
      sameFlavor.find((each) => each.os === of.os) ?? sameFlavor[0] ?? apps[0]
    );
  };
  const ofFlavor = apps.filter((each) => flavorOf(each) === choice.flavor);
  const app = appOf(choice);

  const report = useCallback(
    (value: boolean) => {
      setBusy(value);
      onBusy(value);
    },
    [onBusy],
  );

  if (!app) return null;
  // The demo a panel without one points to: the same app on the other phone first, then any.
  const other =
    ofFlavor.find((each) => each !== app && appHasPhoneDemo(each)) ??
    apps.find((each) => each !== app && appHasPhoneDemo(each));
  const panel = `demo-${platform.slug}-panel-${flavorOf(app)}-${app.os}`;
  const choose = (next: { flavor: AppFlavor; os: PhoneOs }) => {
    if (busy) return;
    setChoice(next);
    const chosen = appOf(next);
    if (chosen && chosen !== app) onApp(appSlug(chosen));
  };

  return (
    <div>
      <div className="mb-6 flex flex-wrap items-center gap-2">
        {flavors.length > 1 ? (
          <AppTabs
            label={`${platform.name} app`}
            idPrefix={`demo-${platform.slug}-app`}
            options={flavors.map((flavor) => ({
              value: flavor,
              name: FLAVOR_NAME[flavor],
            }))}
            current={flavorOf(app)}
            busy={busy}
            panel={panel}
            onChoose={(flavor) => choose({ flavor, os: app.os })}
          />
        ) : null}
        {ofFlavor.length > 1 ? (
          <AppTabs
            label={`${makerName(platform, app, flavors.length)} on`}
            idPrefix={`demo-${platform.slug}-os`}
            options={ofFlavor.map((each) => ({
              value: each.os,
              name: OS_TAB[each.os],
            }))}
            current={app.os}
            busy={busy}
            panel={panel}
            onChoose={(os) => choose({ flavor: flavorOf(app), os })}
          />
        ) : null}
      </div>
      <div
        id={panel}
        role="tabpanel"
        aria-labelledby={`demo-${platform.slug}-os-${app.os}`}
      >
        {appHasPhoneDemo(app) ? (
          // Keyed by app, so a switch starts the other app's demo afresh and ends this one's.
          <PhoneDemo
            key={panel}
            platform={platform}
            app={app}
            onBusy={report}
            onWebDemo={onWebDemo}
          />
        ) : (
          <PlannedDemo
            key={panel}
            platform={platform}
            maker={makerName(platform, app, flavors.length)}
            os={app.os}
            liveOn={
              other
                ? flavorOf(other) === flavorOf(app)
                  ? {
                      label: `it on ${OS_NAME[other.os]}`,
                      does: `as it does on ${OS_NAME[other.os]}`,
                    }
                  : {
                      label: `${FLAVOR_NAME[flavorOf(other)]} on ${OS_NAME[other.os]}`,
                      does: `as ${FLAVOR_NAME[flavorOf(other)]} does on ${OS_NAME[other.os]}`,
                    }
                : undefined
            }
            screen={app.screen}
            inset={app.inset}
            onTryAndroid={() =>
              other
                ? choose({ flavor: flavorOf(other), os: other.os })
                : undefined
            }
          />
        )}
      </div>
    </div>
  );
}
