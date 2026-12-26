import type { PlatformSlug } from "../site.config.ts";

const MARK: Record<PlatformSlug, { text: string; className: string }> = {
  android: { text: "A", className: "bg-android text-android-ink" },
  ios: {
    text: "iOS",
    className: "bg-ios text-ios-ink ring-1 ring-slate-300 dark:ring-slate-600",
  },
  flutter: { text: "F", className: "bg-flutter text-flutter-ink" },
  "react-native": {
    text: "RN",
    className: "bg-react-native text-react-native-ink",
  },
  kmp: { text: "K", className: "bg-kmp text-kmp-ink" },
};

/** A tile in the platform's color. Not the platform's logo: the site uses no one else's. */
export function PlatformMark({
  slug,
  className = "size-10 text-sm",
}: {
  slug: PlatformSlug;
  className?: string;
}) {
  const mark = MARK[slug];
  return (
    <span
      className={`flex shrink-0 items-center justify-center rounded-xl font-bold tracking-tight ${mark.className} ${className}`}
      aria-hidden
    >
      {mark.text}
    </span>
  );
}
