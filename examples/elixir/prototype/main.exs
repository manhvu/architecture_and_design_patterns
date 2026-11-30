# Prototype registry holds base; clones copy then tweak.
base = %{kind: "goblin", hp: 100, speed: 10}
fast = %{base | speed: 16}
strong = %{base | hp: 140}
IO.puts("[Prototype] Base goblin hp=#{base.hp} speed=#{base.speed}")
IO.puts("[Prototype] Fast clone hp=#{fast.hp} speed=#{fast.speed}")
IO.puts("[Prototype] Strong clone hp=#{strong.hp} speed=#{strong.speed}")
