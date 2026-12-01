return {
  name = "jeff",
  display = "Jeff",
  quests = {
    {
      name = "coockie",
      title = "Il biscotto di Jeff",
      level_required = 1,
      completed = false,
      started = false,
      state = 1,
      chat = {
        start = {
          "Ehi, faccia nuova! Io sono Jeff.",
          "Faccio i biscotti migliori di Arcadia, ma li regalo solo a chi si da' da fare.",
          "Finisci quello che ti ha chiesto Steve e torna da me."
        },
        state = {
          "Non hai ancora finito con Steve?",
          "Niente lavoro, niente biscotto."
        },
        quit = {
          "Steve mi ha detto che te la sei cavata bene.",
          "Ecco, tieni un biscotto.",
          "Premi F per mangiarlo quando sei ferito."
        }
      },
      purpose = {
        talk = {},
        mission = {
            {
              quest = "tutorial",
              label = "Benvenuto ad Arcadia",
              completed = false
            }
        }
      },
      reward = {
        money = 10,
        exp = 10,
        food = "A0001"
      }
    }
  },
  speak = {
    {"I miei biscotti rimettono in piedi chiunque."},
    {"La grotta e' in fondo a questa strada, verso sud.", "Io ci starei alla larga."},
    {"Il villaggio? Segui la strada, non puoi sbagliare."},
  }
}
