# Economía de munición y curas por capítulo

Generado con `python3 tools/audit_economy.py` (lee las escenas). Salud de enemigos: común 7, pálido 8, obrero 7, quemado 7, corredor 6, soldado 10, pesado 11; Rosa-Skull 150. Daño por disparo: pistola 1, fusil 1, Mauser 2, escopeta 5, francotirador 7, lanzagranadas 9, bazuca 16.

```
== Cap 1 Estación: 10 salas, 6 enemigos {'infected_burnt': 1, 'infected_pale': 2, 'infected_worker': 2, 'infected_heavy': 1}
   munición {'9mm': 89} | curas 2 | armas []
== Cap 2 Las vías: 10 salas, 17 enemigos {'infected_fast': 4, 'infected_worker': 6, 'infected_pale': 3, 'infected_heavy': 1, 'infected_burnt': 3}
   munición {'grenades': 2, 'rifle': 15, 'shells': 16, '9mm': 26, 'rockets': 1} | curas 6 | armas ['shotgun']
== Cap 3 Buin: 11 salas, 14 enemigos {'infected_worker': 4, 'infected_pale': 4, 'infected_soldier': 3, 'infected_fast': 3}
   munición {'rifle': 60, '9mm': 66, 'grenades': 2, 'shells': 17} | curas 7 | armas ['assault_rifle', 'mauser']
== Cap 4 Maestranza: 13 salas, 23 enemigos {'infected_worker': 10, 'infected_soldier': 2, 'infected_pale': 6, 'infected_fast': 2, 'infected_burnt': 1, 'infected_heavy': 2}
   munición {'9mm': 85, 'rifle': 32, 'shells': 23, 'grenades': 1} | curas 8 | armas ['sniper_rifle', 'grenade_launcher']
== Cap 5 Centro de Nos: 15 salas, 12 enemigos {'infected_pale': 4, 'infected_soldier': 1, 'infected_worker': 4, 'infected_fast': 2, 'infected_burnt': 1}
   munición {'9mm': 68, 'rockets': 1, 'rifle': 19, 'shells': 19, 'grenades': 2} | curas 5 | armas ['bazooka']
```

Lectura: los capítulos 1 a 4 traen munición de sobra para los enemigos que hay (se puede fallar bastante). El capítulo 5 era justo para el jefe final; se agregaron fusil +10, granadas +2 y un onigiri extra en el preaislamiento (2026-12-01).
