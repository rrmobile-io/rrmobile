import {
  ArrowRight,
  Bug,
  ChartColumn,
  Database,
  FlaskConical,
  Globe,
  Headset,
} from "lucide-react";
import type { ComponentType } from "react";

import { docs } from "../site.config.ts";
import { SectionHeading } from "./SectionHeading.tsx";

interface UseCase {
  icon: ComponentType<{ className?: string }>;
  title: string;
  text: string;
  href?: string;
}

const useCases: UseCase[] = [
  {
    icon: Bug,
    title: "Bug reports",
    text: "See the steps that led to a broken screen or a crash, instead of guessing from a stack trace.",
  },
  {
    icon: Headset,
    title: "Customer support",
    text: "Replay the session behind a support ticket, with typed text masked.",
  },
  {
    icon: ChartColumn,
    title: "Product analytics",
    text: "Put the sessions behind a funnel or a drop-off next to the numbers.",
  },
  {
    icon: FlaskConical,
    title: "Testing",
    text: "Replay a test run on a device or an emulator, screen by screen.",
  },
  {
    icon: Globe,
    title: "Web views",
    text: "Checkout, help and account pages inside a web view replay in their place in the app.",
    href: docs.webViews,
  },
  {
    icon: Database,
    title: "Your own backend",
    text: "Events come to your app through a callback, and an uploader sends them where you choose.",
    href: docs.delivery,
  },
];

export function UseCases() {
  return (
    <section className="py-20 sm:py-24">
      <div className="section">
        <SectionHeading
          eyebrow="Use cases"
          title="For anything that needs mobile replay"
        />
        <ul className="mt-12 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {useCases.map(({ icon: Icon, title, text, href }) => (
            <li key={title} className="card p-6">
              <span className="flex size-10 items-center justify-center rounded-xl bg-brand-50 text-brand-700 ring-1 ring-brand-100 dark:bg-brand-950 dark:text-brand-300 dark:ring-brand-900">
                <Icon className="size-5" aria-hidden />
              </span>
              <h3 className="mt-5 font-semibold text-slate-900 dark:text-white">
                {title}
              </h3>
              <p className="mt-2 text-sm leading-relaxed text-slate-600 dark:text-slate-400">
                {text}
              </p>
              {href ? (
                <a
                  href={href}
                  className="mt-3 inline-flex items-center gap-1 text-sm font-medium text-brand-700 hover:underline dark:text-brand-300"
                >
                  Read how
                  <ArrowRight className="size-3.5" aria-hidden />
                </a>
              ) : null}
            </li>
          ))}
        </ul>
      </div>
    </section>
  );
}
