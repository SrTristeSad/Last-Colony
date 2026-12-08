-- Costs, footprint and storage capacity are editable here.
return {
 floor={name="Piso",layer="floor",needs={wood=2}},
 wall={name="Parede",layer="edge",needs={wood=3}},
 door={name="Porta",layer="edge",needs={wood=4}},
 chest={name="Bau",layer="furniture",needs={wood=5},slots=12},
 bench={name="Bancada",layer="furniture",needs={wood=5,stone=3}}
}
