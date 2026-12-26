import { useRef } from "react";

/** One small switch of a platform's apps: React Native or Expo, or Android or iOS. */
export function AppTabs<T extends string>({
  label,
  idPrefix,
  options,
  current,
  busy,
  panel,
  onChoose,
}: {
  label: string;
  idPrefix: string;
  options: { value: T; name: string }[];
  current: T;
  busy: boolean;
  panel: string;
  onChoose: (value: T) => void;
}) {
  const tabs = useRef<(HTMLButtonElement | null)[]>([]);
  const move = (from: number, step: number) => {
    if (busy) return;
    const next = (from + step + options.length) % options.length;
    const option = options[next];
    if (!option) return;
    onChoose(option.value);
    tabs.current[next]?.focus();
  };
  return (
    <div
      role="tablist"
      aria-label={label}
      className="flex w-fit gap-1 rounded-full bg-slate-100 p-1 ring-1 ring-slate-200 dark:bg-slate-800/70 dark:ring-slate-700"
    >
      {options.map((option, index) => {
        const selected = option.value === current;
        const locked = busy && !selected;
        return (
          <button
            key={option.value}
            ref={(element) => {
              tabs.current[index] = element;
            }}
            type="button"
            role="tab"
            id={`${idPrefix}-${option.value}`}
            aria-selected={selected}
            aria-controls={selected ? panel : undefined}
            tabIndex={selected ? 0 : -1}
            disabled={locked}
            title={locked ? "Finish or cancel the demo first" : undefined}
            onClick={() => onChoose(option.value)}
            onKeyDown={(event) => {
              if (event.key === "ArrowRight" || event.key === "ArrowLeft") {
                event.preventDefault();
                move(index, event.key === "ArrowRight" ? 1 : -1);
              }
            }}
            className={`rounded-full px-3.5 py-1 text-xs font-medium transition-colors disabled:cursor-not-allowed disabled:opacity-50 ${
              selected
                ? "bg-white text-slate-900 shadow-sm ring-1 ring-slate-200 dark:bg-slate-950 dark:text-white dark:ring-slate-700"
                : "text-slate-600 hover:text-slate-900 dark:text-slate-300 dark:hover:text-white"
            }`}
          >
            {option.name}
          </button>
        );
      })}
    </div>
  );
}
