icon = { src: "/icon.png", type: "image/png", sizes: "512x512" }

JSON.generate(
  name: "Ascent",
  icons: [ icon, icon.merge(purpose: "maskable") ],
  start_url: "/",
  display: "standalone",
  scope: "/",
  description: "Ascent.",
  theme_color: "red",
  background_color: "red"
)
