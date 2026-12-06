return {
  name = "guardia2",
  display = "Capitano Bruno",
  -- he leaves his post for good when the player refuses his gold
  unless = "sfida_bruno",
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
    },
    -- the choice of the story: the player knows who pays the bandits
    {
      name = "resa",
      title = "Il sigillo delle guardie",
      requires = "miniera",
      completed = false,
      chat = {
        start = {
          "Eccoti. Hai una faccia scura, oggi.",
          "...Sei stato nella miniera. E hai parlato con Ettore.",
          "Non l'ho ucciso, hai visto? Non ne ho avuto il coraggio. Questo dovrebbe contare qualcosa.",
          "Ascolta: quell'oro stava sotto i nostri piedi e non serviva a nessuno. Io l'ho solo raccolto.",
          "Trecento monete adesso, e una parte ogni mese. Tu nella miniera non ci sei mai entrato. Allora?"
        }
      },
      choice = {
        {
          label = "Rifiuta: 'Posa la spada, Bruno. E' finita.'",
          flag = "sfida_bruno",
          fight = true,
          chat = {
            "Peccato. Mi stavi quasi simpatico.",
            "Nessuno ha visto niente, quaggiu'. E nessuno vedra' te."
          }
        },
        {
          label = "Accetta l'oro e taci",
          flag = "fine_oro",
          reward = {money = 300},
          chat = {
            "Sapevo che eri una persona ragionevole.",
            "La strada restera' tranquilla. A modo mio.",
            "E adesso vai da Anna. Dille che suo padre e' morto nel crollo, e che tu c'eri."
          }
        }
      }
    }
  },
  speak = {
    {"Tengo d'occhio la strada giorno e notte."},
    {"La miniera oltre la grotta? Crollata anni fa. Non c'e' niente da vedere, la' dentro."},
    {"Prima fatti conoscere da Steve, poi ne riparliamo."},
  }
}
