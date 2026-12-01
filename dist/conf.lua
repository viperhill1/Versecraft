function love.conf(t)
  t.identity = "SCCompanion"
  t.appendidentity = true   -- les fichiers intégrés à l'exe passent avant le dossier utilisateur (%APPDATA%)
  t.version = "11.5"
  t.window.title = "Versecraft — Star Citizen crafting & mining"
  t.window.width = 1360
  t.window.height = 820
  t.window.minwidth = 1100
  t.window.minheight = 640
  t.window.resizable = true
  t.window.vsync = 1
  t.window.msaa = 2
  t.modules.joystick = false
  t.modules.physics = false
  t.modules.audio = false
  t.modules.sound = false
  t.modules.video = false
end
