defmodule GazzettaPerTuttiWeb.GlossaryLive do
  use GazzettaPerTuttiWeb, :live_view

  alias GazzettaPerTutti.Glossary

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Glossario")
     |> assign(:entries, Glossary.entries())}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <section class="mb-10">
        <.link
          id="back-to-acts"
          navigate={~p"/"}
          class="mb-6 inline-flex items-center gap-1 text-sm font-medium text-stone-500 transition hover:text-stone-900 dark:text-stone-400 dark:hover:text-stone-100"
        >
          <.icon name="hero-arrow-left-mini" class="size-4" /> Torna alle norme
        </.link>
        <h1 class="font-serif text-4xl sm:text-5xl font-semibold tracking-tight text-stone-900 dark:text-stone-50">
          Glossario
        </h1>
        <p class="mt-4 text-lg leading-relaxed text-stone-600 dark:text-stone-300">
          Le parole che trovi nella Gazzetta Ufficiale, spiegate in poche righe.
        </p>
      </section>

      <dl
        id="glossary"
        class="divide-y divide-stone-200 border-y border-stone-200 dark:divide-stone-800 dark:border-stone-800"
      >
        <div
          :for={entry <- @entries}
          id={entry.id}
          class={
            [
              "group/entry relative scroll-mt-24 py-6",
              # Marks the term a reader arrived at from a definition on a card.
              "before:absolute before:inset-y-6 before:-left-4 before:w-0.5 before:rounded-full before:bg-emerald-500 before:opacity-0 before:transition target:before:opacity-100"
            ]
          }
        >
          <dt class="font-serif text-lg font-semibold text-stone-900 transition group-target/entry:text-emerald-700 dark:text-stone-100 dark:group-target/entry:text-emerald-400">
            {entry.term}
          </dt>
          <dd class="mt-1 leading-relaxed text-stone-700 dark:text-stone-300">{entry.definition}</dd>
        </div>
      </dl>
    </Layouts.app>
    """
  end
end
