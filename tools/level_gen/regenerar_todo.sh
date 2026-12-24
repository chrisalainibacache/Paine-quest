#!/usr/bin/env bash
# Regenera TODAS las piezas y salas desde sus generadores (.py). En un PR, si después de
# esto `git diff` muestra cambios, hay un .tscn que no coincide con su generador.
set -e
cd "$(dirname "$0")/../.."
for s in train_props station_props props props2 props3 office_props service_props cloth_props ramp_gate items food ammo_items buin_props tunnels \
         platform waiting_room ticket_office service_corridor storeroom south_platform oficina_jefe banos sala_maquinas cabina_senales \
         track_north derailed_train wagon_interior convoy_side underpass switch_house vagon_reventado sala_locomotora galpon_carga pasarela_convoy cuarto_drenaje \
         buin_bridge buin_checkpoint buin_field buin_station buin_warehouse buin_vineyard buin_shed canal_riego caseta_bomba patio_cosecha pasarela_vina zone_buin \
         data_maestranza maestranza_acceso maestranza_guardia patio_herramientas maestranza_oficina maestranza_enfermeria maestranza_vestuario maestranza_pasillo_cuarentena maestranza_cuarentena_tomas \
         maestranza_taller maestranza_cuarto_herramientas maestranza_fosa maestranza_puesto_sanitario patio_maniobras zone_maestranza \
         data_nos nos_atrio nos_laboratorio_humedo nos_archivo nos_sala_muestras nos_enfermeria nos_quirofano nos_mortuorio nos_camara_fria nos_celdas nos_control_contencion nos_transferencia nos_anden_vagon nos_pasillo_tecnico nos_preaislamiento nos_sala_aislamiento zone_nos \
         title chapter_end inventory creature_door puzzle_lab encounter_lab skull_arena; do
    python3 "tools/level_gen/$s.py" > /dev/null
done
echo "regenerado"
