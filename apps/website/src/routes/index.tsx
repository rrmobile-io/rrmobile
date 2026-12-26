import { Link, createFileRoute } from "@tanstack/react-router";
import {
  ArrowRight,
  BookOpen,
  Bug,
  ChartColumn,
  CirclePlay,
  Database,
  FlaskConical,
  Globe,
  Headset,
  Layers,
  Lock,
  Shapes,
  Smartphone,
  Workflow,
} from "lucide-react";
import type { ComponentType, ReactNode } from "react";

import { CodeBlock } from "../components/CodeBlock.tsx";
import { Demo } from "../components/Demo.tsx";
import { PlatformMark } from "../components/PlatformMark.tsx";
import { kotlinSample, rrwebSample, wireframeSample } from "../lib/content.ts";
import { demo, docs, platforms, site } from "../site.config.ts";

export const Route = createFileRoute("/")({
  head: () => ({ links: [{ rel: "canonical", href: `${site.url}/` }] }),
  component: Home,
});

function Home() {
  return (
    <>
      <Hero />
      <Platforms />
      <UseCases />
      <RecordAndReplay />
      <HowItWorks />
      <ClosingCall />
    </>
  );
}

function Hero() {
  return (
    <section className="relative overflow-hidden">
      <div
        className="pointer-events-none absolute inset-x-0 top-0 -z-10 h-[38rem] bg-gradient-to-b from-brand-50 via-white to-white dark:from-brand-950/50 dark:via-slate-950 dark:to-slate-950"
        aria-hidden
      />
      <div
        className="pointer-events-none absolute top-24 left-1/2 -z-10 size-[42rem] -translate-x-1/2 rounded-full bg-brand-200/40 blur-3xl dark:bg-brand-700/15"
        aria-hidden
      />
      <div className="section pt-16 pb-12 text-center sm:pt-24">
        <p className="inline-flex items-center gap-2 rounded-full border border-brand-200 bg-white/70 px-3.5 py-1.5 text-xs font-medium text-brand-800 dark:border-brand-800 dark:bg-brand-950/60 dark:text-brand-200">
          <span className="size-1.5 rounded-full bg-brand-500" aria-hidden />
          Open source · MIT license · Built on rrweb
        </p>
        <h1 className="mx-auto mt-6 max-w-4xl text-4xl leading-[1.08] font-semibold tracking-tight text-balance text-slate-900 sm:text-6xl lg:text-7xl dark:text-white">
          Replay every tap in your{" "}
          <span className="text-brand-600 dark:text-brand-400">mobile app</span>
          .
        </h1>
        <p className="mx-auto mt-6 max-w-2xl text-lg leading-relaxed text-pretty text-slate-600 dark:text-slate-300">
          {site.name} records your app's screens, taps and scrolling as UI
          structure, not screenshots, and replays them in rrweb's player. Native
          SDKs for Android and iOS, and SDKs for React Native, Flutter and
          Kotlin Multiplatform.
        </p>
        <div className="mt-9 flex flex-wrap items-center justify-center gap-3">
          <a href="#demo" className="button-primary px-6 py-3 text-[0.95rem]">
            <CirclePlay className="size-4" aria-hidden />
            Try the live demo
          </a>
          <a
            href={docs.home}
            className="button-secondary px-6 py-3 text-[0.95rem]"
          >
            <BookOpen className="size-4" aria-hidden />
            Read the docs
          </a>
        </div>
        <p className="mt-5 text-sm text-slate-500 dark:text-slate-400">
          Free and open source. No screenshots, ever. What users type is masked
          by default.
        </p>
      </div>
      <div className="section pb-20">
        <Demo switchable />
      </div>
    </section>
  );
}

function SectionHeading({
  eyebrow,
  title,
  children,
}: {
  eyebrow: string;
  title: string;
  children?: ReactNode;
}) {
  return (
    <div className="mx-auto max-w-2xl text-center">
      <p className="eyebrow">{eyebrow}</p>
      <h2 className="mt-3 text-3xl font-semibold tracking-tight text-balance text-slate-900 sm:text-4xl dark:text-white">
        {title}
      </h2>
      {children ? (
        <p className="mt-4 text-pretty text-slate-600 dark:text-slate-400">
          {children}
        </p>
      ) : null}
    </div>
  );
}

function Platforms() {
  return (
    <section className="border-y border-slate-200 bg-slate-50/70 py-20 dark:border-slate-800 dark:bg-slate-900/30">
      <div className="section">
        <SectionHeading
          eyebrow="Platforms"
          title="One format for every mobile platform"
        >
          Each SDK records its own toolkit and emits the same wireframe format.
          A converter turns that format into rrweb events, so one player replays
          them all.
        </SectionHeading>
        <ul className="mt-12 grid gap-4 sm:grid-cols-2 lg:grid-cols-6">
          {platforms.map((platform) => (
            // Three to a row, and the two of the second row in its middle.
            <li
              key={platform.slug}
              className="lg:col-span-2 lg:nth-4:col-start-2"
            >
              <Link
                to="/$platform"
                params={{ platform: platform.slug }}
                className="card group flex h-full flex-col p-5 transition hover:-translate-y-0.5 hover:border-brand-300 hover:shadow-lg hover:shadow-brand-900/5 dark:hover:border-brand-700"
              >
                <div className="flex items-center justify-between">
                  <PlatformMark slug={platform.slug} />
                  <span
                    className={`rounded-full px-2.5 py-1 text-[11px] font-semibold ${platform.status === "recording" ? "bg-brand-100 text-brand-800 dark:bg-brand-900/60 dark:text-brand-200" : "bg-slate-100 text-slate-600 dark:bg-slate-800 dark:text-slate-300"}`}
                  >
                    {platform.statusLabel}
                  </span>
                </div>
                <h3 className="mt-5 font-semibold text-slate-900 dark:text-white">
                  {platform.name}
                </h3>
                <p className="mt-1.5 flex-1 text-sm text-slate-600 dark:text-slate-400">
                  {platform.summary}
                </p>
                <span className="mt-4 inline-flex items-center gap-1 text-sm font-medium text-brand-700 dark:text-brand-300">
                  More about {platform.name}
                  <ArrowRight
                    className="size-3.5 transition group-hover:translate-x-0.5"
                    aria-hidden
                  />
                </span>
              </Link>
            </li>
          ))}
        </ul>
      </div>
    </section>
  );
}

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

function UseCases() {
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

function Point({
  icon: Icon,
  title,
  children,
  href,
}: {
  icon: ComponentType<{ className?: string }>;
  title: string;
  children: ReactNode;
  href?: string;
}) {
  return (
    <li className="flex gap-4">
      <span className="mt-0.5 flex size-9 shrink-0 items-center justify-center rounded-xl bg-white text-brand-700 ring-1 ring-slate-200 dark:bg-slate-900 dark:text-brand-300 dark:ring-slate-700">
        <Icon className="size-[1.1rem]" aria-hidden />
      </span>
      <div>
        <h4 className="font-semibold text-slate-900 dark:text-white">
          {href ? (
            <a
              href={href}
              className="hover:text-brand-700 hover:underline dark:hover:text-brand-300"
            >
              {title}
            </a>
          ) : (
            title
          )}
        </h4>
        <p className="mt-1 text-sm leading-relaxed text-slate-600 dark:text-slate-400">
          {children}
        </p>
      </div>
    </li>
  );
}

function RecordAndReplay() {
  return (
    <section className="pb-20 sm:pb-24">
      <div className="section">
        <SectionHeading
          eyebrow="Record and replay"
          title="Everything between a tap and its replay"
        />
        <div className="mt-12 grid gap-5 lg:grid-cols-2">
          <div className="card bg-gradient-to-br from-slate-50 to-white p-7 sm:p-9 dark:from-slate-900 dark:to-slate-900/40">
            <p className="eyebrow">In the app</p>
            <h3 className="mt-2 text-2xl font-semibold tracking-tight text-slate-900 dark:text-white">
              Open-source SDKs
            </h3>
            <ul className="mt-7 space-y-6">
              <Point
                icon={Layers}
                title="Structure, not screenshots"
                href={docs.structure}
              >
                Views, text, positions and styles, read from the UI tree. The
                screen is never captured or filmed.
              </Point>
              <Point icon={Lock} title="Private by default" href={docs.masking}>
                What users type is masked unless you unmask it, and you can mask
                any text or view yourself.
              </Point>
              <Point
                icon={Shapes}
                title="Controls and drawings as they look"
                href={docs.controls}
              >
                Icons are recorded as their vector paths, and switches, sliders
                and indicators as they are drawn.
              </Point>
              <Point icon={Globe} title="Web pages too" href={docs.webViews}>
                A page inside a web view you choose is recorded with rrweb, and
                replays inside the app's screen.
              </Point>
            </ul>
          </div>
          <div className="card relative overflow-hidden bg-gradient-to-br from-brand-50 to-white p-7 sm:p-9 dark:from-brand-950/70 dark:to-slate-900/40">
            <p className="eyebrow">In the browser</p>
            <h3 className="mt-2 text-2xl font-semibold tracking-tight text-slate-900 dark:text-white">
              Replay with rrweb
            </h3>
            <ul className="mt-7 space-y-6">
              <Point
                icon={Smartphone}
                title="One wireframe format"
                href={docs.format}
              >
                Android, iOS, Flutter, React Native and Kotlin Multiplatform all
                emit the same events, so a replay does not care which platform
                made it.
              </Point>
              <Point icon={Workflow} title="A converter to rrweb">
                The converter turns a recording into rrweb events: every view
                becomes an element, every change a mutation.
              </Point>
              <Point icon={CirclePlay} title="rrweb's player, unmodified">
                Play, pause, skip and speed up a session in the player the web
                already uses, in your own product or tools.
              </Point>
            </ul>
          </div>
        </div>
      </div>
    </section>
  );
}

function HowItWorks() {
  return (
    <section className="border-y border-slate-200 bg-slate-50/70 py-20 sm:py-24 dark:border-slate-800 dark:bg-slate-900/30">
      <div className="section">
        <SectionHeading
          eyebrow="How it works"
          title="From a screen to a replay"
        >
          Start the uploader once. Each view on the screen becomes a wireframe,
          and the converter turns each wireframe into an element rrweb can draw.
        </SectionHeading>
        <div className="mt-12 grid gap-4 lg:grid-cols-3">
          <Stage n={1} title="Start recording, in Kotlin">
            <CodeBlock title="MyApplication.kt" code={kotlinSample} />
          </Stage>
          <Stage n={2} title="The SDK records a wireframe">
            <CodeBlock title="wireframe event" code={wireframeSample} />
          </Stage>
          <Stage n={3} title="The converter makes an rrweb node">
            <CodeBlock title="rrweb event" code={rrwebSample} />
          </Stage>
        </div>
        <p className="mt-6 text-center text-xs text-slate-500 dark:text-slate-400">
          The wireframe and the node are taken from the demo's sample recording.
        </p>
      </div>
    </section>
  );
}

function Stage({
  n,
  title,
  children,
}: {
  n: number;
  title: string;
  children: ReactNode;
}) {
  return (
    <div className="flex min-w-0 flex-col">
      <p className="mb-3 flex items-center gap-2.5 text-sm font-semibold text-slate-900 dark:text-white">
        <span className="flex size-6 items-center justify-center rounded-full bg-brand-400 text-xs text-brand-950">
          {n}
        </span>
        {title}
      </p>
      <div className="flex-1">{children}</div>
    </div>
  );
}

function ClosingCall() {
  return (
    <section className="py-20 sm:py-28">
      <div className="section">
        <div className="relative overflow-hidden rounded-[2rem] bg-brand-950 px-6 py-14 text-center sm:px-12 sm:py-20">
          <div
            className="pointer-events-none absolute -top-32 left-1/2 size-[36rem] -translate-x-1/2 rounded-full bg-brand-500/25 blur-3xl"
            aria-hidden
          />
          <h2 className="relative mx-auto max-w-2xl text-3xl font-semibold tracking-tight text-balance text-white sm:text-5xl">
            See your own taps replayed.
          </h2>
          <p className="relative mx-auto mt-5 max-w-xl text-pretty text-brand-100/80">
            {demo.seconds} seconds in the example app, replayed as you go.
            Nothing to install, and no account to make.
          </p>
          <div className="relative mt-9 flex flex-wrap justify-center gap-3">
            <a href="#demo" className="button-primary px-6 py-3">
              <CirclePlay className="size-4" aria-hidden />
              Try the live demo
            </a>
            {site.repoUrl ? (
              <a
                href={site.repoUrl}
                className="inline-flex items-center gap-2 rounded-full border border-white/20 px-6 py-3 text-sm font-semibold text-white transition hover:bg-white/10"
              >
                Star it on GitHub
              </a>
            ) : (
              <a
                href={docs.home}
                className="inline-flex items-center gap-2 rounded-full border border-white/20 px-6 py-3 text-sm font-semibold text-white transition hover:bg-white/10"
              >
                Read the docs
              </a>
            )}
          </div>
        </div>
      </div>
    </section>
  );
}
