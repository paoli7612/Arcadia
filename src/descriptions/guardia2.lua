return {
  name = "guardia2",
  display = "Capitano Bruno",
  quests = {
    {
      name = "grotta",
      title = "Libera la grotta",
      requires = "tutorial",
      level_required = 1,
      completed = false,
      started = false,
      state = 1,
      chat = {
        start = {
          "Ti manda Steve? Bene, ci serve proprio qualcuno come te.",
          "Dei banditi si sono nascosti nella grotta in fondo alla strada e nessuno osa piu' passare.",
          "Sono quattro, in due sale. Sconfiggili tutti e torna da me: sarai ricompensato."
        },
        state = {
          "I banditi sono ancora nella grotta.",
          "La trovi in fondo alla strada, verso sud. La seconda sala e' oltre la porta in alto."
        },
        quit = {
          "Tutti e quattro? Non ci credo... e invece eccoti qui!",
          "La strada e' di nuovo sicura. Prendi questo arco lungo: te lo sei guadagnato.",
          "Vai al villaggio e racconta tutto ad Anna: aspettava questa notizia da mesi."
        }
      },
      purpose = {
        talk = {},
        mission = {},
        kill = {
          {map = "cave", label = "nella grotta", count = 4, done = 0, completed = false}
        }
      },
      reward = {
        money = 50,
        exp = 60,
        items = {"C0002", "A0026"}
      }
    }
  },
  speak = {
    {"Tengo d'occhio la strada giorno e notte."},
    {"Prima fatti conoscere da Steve, poi ne riparliamo."},
  }
}
