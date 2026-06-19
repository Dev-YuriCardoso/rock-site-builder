import heroImage from "@/assets/rock-stage.jpg";

const Index = () => {
  return (
    <main className="min-h-screen bg-background text-foreground">
      <section className="relative flex min-h-[88vh] overflow-hidden">
        <img
          src={heroImage}
          alt="Palco de show de rock com banda, luzes vermelhas e público"
          width={1600}
          height={960}
          className="absolute inset-0 h-full w-full object-cover"
        />
        <div className="absolute inset-0 bg-background/45" />
        <div className="absolute inset-x-0 bottom-0 h-32 bg-gradient-to-t from-background to-transparent" />

        <div className="relative z-10 mx-auto flex w-full max-w-6xl flex-col justify-between px-6 py-7 md:px-10">
          <header className="flex items-center justify-between border-b border-border/70 pb-5">
            <a href="/" className="text-2xl font-black uppercase tracking-normal text-foreground">
              Rock
            </a>
            <nav className="hidden items-center gap-7 text-sm font-bold uppercase tracking-normal text-foreground/80 md:flex">
              <a href="#agenda" className="transition-colors hover:text-secondary">Agenda</a>
              <a href="#som" className="transition-colors hover:text-secondary">Som</a>
              <a href="#contato" className="transition-colors hover:text-secondary">Contato</a>
            </nav>
          </header>

          <div className="max-w-3xl pb-14 pt-24 md:pt-36">
            <p className="mb-5 inline-flex border border-secondary/70 bg-background/55 px-3 py-1 text-sm font-bold uppercase tracking-normal text-secondary backdrop-blur">
              Site oficial
            </p>
            <h1 className="text-6xl font-black uppercase leading-none tracking-normal text-foreground md:text-8xl">
              Rock
            </h1>
            <p className="mt-6 max-w-2xl text-lg leading-8 text-foreground/86 md:text-2xl">
              Guitarras altas, palco aceso e presença brutal para marcar a nova fase da banda.
            </p>
            <div className="mt-9 flex flex-col gap-3 sm:flex-row">
              <a
                href="#agenda"
                className="inline-flex items-center justify-center bg-primary px-6 py-3 text-sm font-black uppercase tracking-normal text-primary-foreground transition-transform hover:-translate-y-0.5"
              >
                Ver agenda
              </a>
              <a
                href="#som"
                className="inline-flex items-center justify-center border border-foreground/40 bg-background/40 px-6 py-3 text-sm font-black uppercase tracking-normal text-foreground backdrop-blur transition-colors hover:border-secondary hover:text-secondary"
              >
                Ouvir agora
              </a>
            </div>
          </div>
        </div>
      </section>

      <section id="agenda" className="border-y border-border bg-card/40 px-6 py-14 md:px-10">
        <div className="mx-auto grid max-w-6xl gap-8 md:grid-cols-[0.8fr_1.2fr]">
          <h2 className="text-3xl font-black uppercase tracking-normal md:text-5xl">Próximos shows</h2>
          <div className="grid gap-3">
            {[
              ["28 Jun", "Noite elétrica", "São Paulo"],
              ["12 Jul", "Festival garagem", "Curitiba"],
              ["03 Ago", "Rock na rua", "Rio de Janeiro"],
            ].map(([date, title, city]) => (
              <article key={date} className="grid gap-3 border border-border bg-background/70 p-5 sm:grid-cols-[7rem_1fr_auto] sm:items-center">
                <strong className="text-secondary">{date}</strong>
                <span className="text-xl font-black uppercase tracking-normal">{title}</span>
                <span className="text-muted-foreground">{city}</span>
              </article>
            ))}
          </div>
        </div>
      </section>

      <section id="som" className="px-6 py-16 md:px-10" aria-labelledby="som-heading">
        <div className="mx-auto grid max-w-6xl gap-8 md:grid-cols-3">
          <div className="md:col-span-2">
            <h2 id="som-heading" className="text-3xl font-black uppercase tracking-normal md:text-5xl">Volume no limite</h2>
            <p className="mt-5 max-w-2xl text-lg leading-8 text-muted-foreground">
              Um espaço pronto para receber músicas, vídeos, fotos, releases e novidades do projeto Rock.
            </p>
          </div>
          <div id="contato" className="border-l-4 border-primary pl-5">
            <p className="text-sm font-bold uppercase tracking-normal text-secondary">Contato</p>
            <p className="mt-3 text-2xl font-black">booking@rock.com</p>
          </div>
        </div>
      </section>
    </main>
  );
};

export default Index;
