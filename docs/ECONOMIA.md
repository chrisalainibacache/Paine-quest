# Economía de munición y curas por capítulo

Generado con `python3 tools/audit_economy.py` (lee las escenas; los cadáveres de utilería no cuentan). Salud de enemigos: común 7, pálido 8, obrero 7, quemado 7, corredor 6, soldado 10, pesado 11; Skull 120, Rosa-Skull 150. Daño por disparo: pistola 1, fusil 1, Mauser 2, escopeta 5, francotirador 7, lanzagranadas 9, bazuca 16.

## Ahora (2026-12-08: puzzles mínimos + hordas)

```
== Cap 1 Estación: 10 salas, 18 enemigos {'infected': 6, 'infected_burnt': 1, 'infected_police': 5, 'infected_worker': 4, 'infected_heavy': 1, 'infected_pale': 1}
   munición {'9mm': 164, 'shells': 20, 'rifle': 75} | curas 5 | armas ['assault_rifle', 'shotgun']
== Cap 2 Las vías: 10 salas, 36 enemigos {'infected_fast': 6, 'infected_worker': 6, 'infected': 6, 'infected_firefighter': 5, 'infected_pale': 6, 'infected_heavy': 1, 'infected_burnt': 4, 'infected_police': 2}
   munición {'shells': 56, '9mm': 108} | curas 8 | armas ['mauser']
== Cap 3 Buin: 11 salas, 33 enemigos {'infected': 9, 'infected_worker': 6, 'infected_soldier': 7, 'infected_pale': 4, 'infected_firefighter': 3, 'infected_fast': 4}
   munición {'rifle': 165, '9mm': 93, 'shells': 40} | curas 10 | armas ['sniper_rifle']
== Cap 4 Maestranza: 13 salas, 49 enemigos {'infected_worker': 14, 'infected_soldier': 5, 'infected_pale': 9, 'infected': 9, 'infected_fast': 3, 'infected_burnt': 2, 'infected_firefighter': 5, 'infected_heavy': 2}
   munición {'9mm': 152, 'grenades': 26, 'shells': 60, 'rifle': 105} | curas 13 | armas ['grenade_launcher']
== Cap 5 Centro de Nos: 15 salas, 27 enemigos {'infected_pale': 10, 'infected': 7, 'infected_soldier': 5, 'infected_worker': 3, 'infected_fast': 2}
   munición {'9mm': 121, 'rockets': 7, 'rifle': 73, 'shells': 50} | curas 10 | armas ['bazooka']
```

Lectura:
- Los enemigos subieron entre 2× y 2,6× (hordas de `tools/level_gen/hordes.py`); la munición, entre 1,5× y 2× por capítulo, en muchas cajas chicas a la vista (`Supply<n>`) y en los muebles que antes tenían puzzles (sus premios quedaron sueltos).
- Reserva para jefes: el cap. 4 llega a Skull (120) con 26 granadas (≈234 de daño) además del resto; el cap. 5 llega a Rosa-Skull (150) con 7 cohetes (≈112) + 50 cartuchos (≈250).
- Curas: una pequeña cada 3–5 enemigos.

## Antes (2026-12-07)

```
== Cap 1 Estación: 10 salas, 7 enemigos {'infected_burnt': 1, 'infected': 2, 'infected_police': 2, 'infected_heavy': 1, 'infected_worker': 1}
   munición {'9mm': 108} | curas 3 | armas ['mauser']
== Cap 2 Las vías: 10 salas, 15 enemigos {'infected_fast': 4, 'infected_worker': 2, 'infected': 2, 'infected_pale': 3, 'infected_heavy': 1, 'infected_police': 2, 'infected_burnt': 1}
   munición {'shells': 38, '9mm': 55} | curas 6 | armas ['shotgun']
== Cap 3 Buin: 11 salas, 16 enemigos {'infected': 5, 'infected_worker': 2, 'infected_pale': 2, 'infected_firefighter': 1, 'infected_soldier': 3, 'infected_fast': 3}
   munición {'rifle': 115, '9mm': 73, 'shells': 20} | curas 7 | armas ['assault_rifle']
== Cap 4 Maestranza: 13 salas, 27 enemigos {'infected_worker': 7, 'infected_soldier': 2, 'infected_pale': 5, 'infected': 6, 'infected_fast': 2, 'infected_burnt': 1, 'infected_heavy': 2, 'infected_firefighter': 2}
   munición {'9mm': 101, 'shells': 34, 'rifle': 75} | curas 9 | armas ['sniper_rifle']
== Cap 5 Centro de Nos: 15 salas, 14 enemigos {'infected_pale': 4, 'infected': 4, 'infected_soldier': 1, 'infected_worker': 3, 'infected_fast': 2}
   munición {'9mm': 77, 'rockets': 3, 'rifle': 28, 'shells': 24} | curas 6 | armas ['bazooka']
```
