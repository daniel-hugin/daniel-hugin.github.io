---
title: "Inteligencia en los metadatos de un PDF: la rutina de una oficina parlamentaria"
date: 2026-12-07
draft: false
tags: ["metadatos", "OSINT", "PDF"]
categories: ["ingenieria-de-datos"]
series: ["Ingeniería de Datos"]
summary: "Qué cuentan los metadatos de 10.003 PDF publicados: el software de una organización, sus horarios y una impresora que trabajó más que nunca durante el confinamiento."
---


## En resumen

He analizado los metadatos de 10.003 PDF publicados en la web del Partido Popular entre 2006 y 2025. La mayoría son notas e iniciativas de su grupo parlamentario en el Congreso. Sin leer el contenido de ningún documento, los metadatos cuentan con qué software trabaja la organización, en qué horario y desde qué máquinas.

El hallazgo más llamativo es una impresora. Una multifunción Ricoh tuvo su máximo de uso durante el confinamiento de 2020: 63 escaneos en abril, frente a 3 en febrero. Después desapareció del corpus. Los metadatos muestran que alguien acudía unos cuatro días por semana a escanear las iniciativas registradas, y la contratación pública indica que la máquina era del Congreso.

## Qué guarda un PDF además del texto

Cada PDF lleva una ficha técnica que no se ve al abrirlo: los metadatos. Por separado son datos triviales, pero reunidos por miles describen cómo trabaja una organización por dentro.

Estos son los campos que más información aportan:

- **Producer y CreatorTool**: el programa que generó el PDF. Puede ser una versión concreta de Word, un sistema operativo o el modelo exacto de una multifunción.
- **CreateDate**: la fecha y la hora de creación, con la zona horaria configurada en el equipo.
- **Author**: el usuario de Office que creó el documento, que no siempre coincide con quien lo firma.
- **DocumentID**: un identificador único que delata copias y plantillas reutilizadas.

## El corpus y el método

El corpus está formado por 10.003 PDF descargados de la web del partido: notas de prensa, proposiciones no de ley, preguntas, peticiones de comparecencia y alguna documentación oficial del Congreso. De ellos, 9.970 tienen una fecha de creación válida, entre abril de 2006 y mayo de 2025.

El análisis sigue cuatro pasos, todos con herramientas libres:

1. **Extraer** los metadatos con exiftool a un único fichero JSON.
2. **Explorar** con jq desde la terminal: recuentos por programa, por hora y por autor.
3. **Analizar y visualizar** con pandas y matplotlib en un notebook de Jupyter.
4. **Contrastar** con fuentes externas: contratación pública y BOE.

He seguido dos criterios éticos. Todo es información publicada, obtenida de forma pasiva y sin tocar ningún sistema. Además, el campo Author contiene nombres de trabajadores que no son figuras públicas: el análisis los trata como etiquetas anónimas y este artículo no nombra a nadie.

El objetivo es el método, no la organización. Cualquiera que publique PDF deja huellas parecidas.

La distribución por años muestra el volumen de cada época y sus huecos, que conviene tener presentes antes de comparar periodos:

![Documentos por año de creación](/images/0401-documentos-por-fecha-de-creacion.png)

## Con qué trabaja la organización

Word domina: 8.752 documentos, el 87 %, se exportaron directamente desde Microsoft Word. El resto se reparte entre escáneres, Acrobat, ordenadores Mac y servicios online.

![Documentos por tipo de herramienta](/images/0402-documentos-por-tipo-de-herramienta.png)

| Origen del PDF | Documentos | Qué revela |
| --- | --- | --- |
| Microsoft Word (9 versiones) | 8.752 | La evolución del parque de software, de Office 2007 a Microsoft 365 |
| Escáneres y multifunción | \~450 | Modelos concretos de Canon, Konica Minolta y Ricoh |
| Servicios online | 112 | iLovePDF (98), Google Docs, Canva, Soda PDF y Adobe online |
| macOS e iOS | \~65 | La compilación exacta del sistema operativo de cada equipo |

**Software sin soporte.** Hay 337 documentos creados con versiones de Word que ya no recibían actualizaciones de seguridad. Hay documentos de Word 2007 hasta 2024, aunque su soporte terminó en 2017, y de Word 2010 entre 2021 y 2023. También aparecen Macs con versiones de macOS abandonadas en 2023 y 2024. Es superficie de ataque visible desde fuera, sin necesidad de acceder a ningún sistema.

![Documentos por versión de Word y año](/images/0403-documentos-por-version-de-word.png)

**Servicios de terceros.** Los documentos procesados en servicios online son pocos, apenas un 1 %, pero aparecen todos los años desde 2018. Subir un borrador a un conversor web supone entregar una copia a un tercero, aunque el documento acabe siendo público.

![Documentos procesados con servicios online de terceros](/images/0404-documentos-con-servicios-de-terceros.png)

**Escáneres por épocas.** Los escaneos se concentran en periodos muy definidos: Canon con el software eCopy en 2009–2010, Canon y Konica Minolta de forma residual en 2015–2017, una flota Ricoh en 2018–2020 y casi nada después.

![Documentos escaneados por año y máquina](/images/0405-escaneres-por-epocas.png)

## Una impresora durante el confinamiento

La Ricoh MP C6004ex concentra el 89 % de sus escaneos de 2020 entre marzo y junio, los meses del estado de alarma. Después apenas deja rastro, y en 2021 desaparece del corpus.

![Escaneos de la Ricoh MP C6004ex por mes en 2020](/images/0409-ricoh-2020.png)

Los nombres de los ficheros indican qué se escaneaba: casi todo son copias de iniciativas ya registradas en el Congreso, como proposiciones no de ley, preguntas, peticiones de comparecencia o solicitudes de datos sobre mascarillas y test.

**Antes de fiarse de las horas, hay que comprobarlas.** Cada fecha de creación lleva el desfase horario del equipo que generó el PDF: `+0100` en horario de invierno y `+0200` en verano. Si el reloj de la Ricoh estaba bien configurado, el desfase debería variar con el cambio de hora, que en 2020 fue la madrugada del domingo 29 de marzo. Es exactamente lo que ocurre:

| Escaneos de marzo de 2020 | Desfase registrado |
| --- | --- |
| Del 2 al 27 de marzo (17 escaneos) | `+0100`, horario de invierno |
| 30 y 31 de marzo (5 escaneos) | `+0200`, horario de verano |

La comprobación es sencilla. Exiftool devuelve cada fecha con su desfase al final (por ejemplo, `2020-03-27T11:25:38+0100`), así que basta con listar la fecha y el desfase de los escaneos de marzo y ver dónde cambia:

```bash
jq -r '.[] | select(.Producer == "RICOH MP C6004ex" and (.CreateDate // "" | startswith("2020-03")))
       | [.CreateDate[0:10], .CreateDate[19:]] | @tsv' meta.json | sort | uniq -c
```

Para todo el corpus, el notebook hace lo mismo de forma sistemática: convierte cada fecha a la zona horaria de Madrid, calcula qué desfase le correspondía ese día y lo compara con el que registró el equipo. Este es el fragmento que lo hace, con pandas:

```python
import pandas as pd

df = pd.read_json("meta.json")
# 1. La fecha registrada, convertida a la hora oficial de Madrid
df["ts"] = (pd.to_datetime(df["CreateDate"], format="%Y-%m-%dT%H:%M:%S%z", utc=True, errors="coerce")
              .dt.tz_convert("Europe/Madrid"))
# 2. El desfase que registró el equipo (lo que va tras los segundos)
df["desfase"] = df["CreateDate"].astype(str).str[19:].str.replace(":", "", regex=False)
# 3. ¿Coincide con el desfase que correspondía en Madrid ese día?
df["hora_madrid"] = df["desfase"] == df["ts"].dt.strftime("%z")

ricoh = df[df["Producer"] == "RICOH MP C6004ex"]
print(f"{ricoh['hora_madrid'].mean():.0%} de los escaneos de la Ricoh llevan la hora de Madrid")
```

La clave está en el paso 3: la base de datos de zonas horarias que usa pandas sabe que el 27 de marzo de 2020 Madrid estaba en `+0100` y el 30 en `+0200`. Si el desfase registrado por la máquina coincide con ese, su reloj seguía la hora oficial.

En el caso de la Ricoh coinciden, así que las horas de los escaneos son reales. Además, ningún documento se creó más de un año antes de publicarse, lo que descarta que las fechas de creación vengan arrastradas de plantillas antiguas.

Las horas de creación muestran cómo se trabajaba. Los escaneos no llegan de uno en uno, sino en lotes: el 27 de marzo, tres documentos en 14 segundos; el 27 de abril, trece en tres cuartos de hora. Es el rastro del alimentador automático, la bandeja de las impresoras multifunción que permite cargar un taco de hojas y escanearlas seguidas sin colocarlas una a una sobre el cristal. Los lotes se hacían casi siempre a primera hora de la tarde, entre las 13 y las 16 horas.

![Lotes de escaneo de la Ricoh en 2020](/images/0406-lotes-de-escaneo.png)

El patrón encaja con el horario general de la organización. La mayoría de los documentos del corpus se generan entre las 9 y las 19 horas, con el máximo a mediodía, antes de la pausa para comer, y una actividad más baja pero sostenida durante la tarde.

![Mapa de actividad por día de la semana y hora](/images/0408-mapa-de-actividad-por-horas.png)

Por último, la fecha que figura en el nombre de cada fichero, la de su publicación, llega a ir hasta 19 días por detrás del escaneo. Durante el confinamiento, primero se registraba, después se escaneaba y, más tarde, se publicaba.

## ¿Seguía alguien yendo a la oficina?

Un pico en una gráfica no explica nada por sí solo. La explicación más directa es que, durante el confinamiento, alguien seguía acudiendo a la oficina para escanear. Si fuera así, los escaneos tendrían que repartirse por los días laborables, semana tras semana, y no concentrarse en unas pocas visitas.

Es lo que muestran los metadatos. Entre el 23 de marzo y el 22 de mayo hubo escaneos en 32 de los 41 días laborables, casi siempre cuatro o cinco días por semana. La actividad solo se detuvo en Semana Santa, y nunca hubo escaneos en fin de semana ni en festivo.

![Días con escaneos de la Ricoh por semana durante el estado de alarma, frente a los días laborables](/images/0410-ricoh-2020-dias-laborables.png)

Los extremos del periodo también encajan. En la primera semana de la alarma no hubo ningún escaneo, y desde finales de mayo, con la desescalada, la actividad se fue apagando. No es el patrón de una visita ocasional, sino el de una presencia regular, de unos cuatro días por semana y en horario de oficina.

## De los metadatos a la contratación pública

Una multifunción no se mueve: todo lo que sale de una misma máquina se escaneó en el mismo lugar. Los metadatos no dicen cuál, pero la contratación pública puede ponerle dirección.

- **2015.** Los contratos menores del Congreso incluyen un suministro de equipos multifunción de Canon, la marca que domina el corpus antes de Ricoh ([contratos menores, 3.er trimestre de 2015](https://www.congreso.es/gl/cem/contratmenor3t2015)).
- **Diciembre de 2017.** El Congreso adjudica a Ricoh España el arrendamiento y mantenimiento de sus equipos de reprografía por 1.712.604 € sin IVA. Ricoh se impone a otras seis empresas, entre ellas Konica Minolta y Canon ([adjudicación](https://www.congreso.es/webpublica/ficherosportal/AdjSumRepr2017.pdf), [formalización](https://www.congreso.es/webpublica/ficherosportal/FormSumRepr2017.pdf)).
- **2018.** Aparece la primera Ricoh en el corpus. Antes de esa fecha no hay ninguna.
- **2023.** El Congreso vuelve a licitar la reprografía en dos lotes ([BOE-B-2023-324](https://boe.es/boe/dias/2023/01/05/pdfs/BOE-B-2023-324.pdf)). Las últimas Ricoh del corpus son de 2022 y 2023. Queda por confirmar qué empresa ganó.

### Lo que dice el pliego técnico

El pliego de prescripciones técnicas del contrato de 2017 se publicó en el [Boletín Oficial de las Cortes Generales (BOCG-12-D-109)](https://www.congreso.es/public_oficiales/L12/CONG/BOCG/D/BOCG-12-D-109.PDF), en las páginas 74 a 86. No menciona modelos concretos, pero aporta dos pruebas.

**Las tres Ricoh encajan con los grupos del pliego.** El Congreso clasifica sus equipos por velocidad. Tres de esos grupos son multifunción en color, y cada Ricoh del corpus encaja en uno de ellos:

| Grupo del pliego | Velocidad exigida | Ricoh del corpus | Velocidad del modelo |
| --- | --- | --- | --- |
| Grupo 3 | 30 ppm, color | MP C3004ex | 30 ppm |
| Grupo 4 | 45 ppm, color | MP C4504ex | 45 ppm |
| Grupo 5 | 60 ppm, color | **MP C6004ex** | 60 ppm |

Las velocidades de los modelos proceden de sus fichas técnicas oficiales: en esta serie de Ricoh, el número del modelo indica las páginas por minuto. El pliego exige además que estos equipos escaneen en color, con alimentador automático y con envío a buzones: justo el escaneo por lotes que reflejan los metadatos.

**El inventario anterior coincide con los escáneres antiguos del corpus.** El pliego incluye un anexo con las máquinas que tenía el Congreso antes de 2017, con su marca, modelo y fecha de alta. Los modelos que aparecen en los PDF de 2009 a 2017 figuran en esa lista:

| En el corpus (Producer) | En el inventario del Congreso |
| --- | --- |
| Canon iR C5185 (2009–2015) | 3 unidades «IRC 5185», dadas de alta entre 2008 y 2009 |
| Canon iR 5800C (2010) | 1 unidad «IR-5800CN», de 2005 |
| Canon iR 5870C (2010) | 1 unidad «IR 5870 CN», de 2006 |
| Konica Minolta bizhub C554e (2015, 2017) | 5 unidades |
| Konica Minolta bizhub C652 (2015) | 2 unidades, de 2011 |
| Canon MF8300C Series (2015–2017) | «MF-8330» e «i-SENSYS MF8360CdN», probablemente de la misma serie |

Casi todos los escáneres del corpus, a lo largo de quince años, figuran en el inventario o en los requisitos del Congreso. Que otra oficina tuviera por casualidad la misma combinación de Canon, Konica Minolta y Ricoh en las mismas épocas resulta muy improbable. Todo indica que el grupo escaneaba sus documentos en máquinas del Congreso.

### Por qué desaparece la Ricoh en 2020

Si el contrato, con una duración prevista de 44 meses, seguía vigente, ¿por qué la Ricoh deja de aparecer en verano de 2020?

Porque solo la vemos cuando la web publica algo escaneado con ella. La máquina pudo seguir en su sitio; lo que terminó fue la costumbre de escanear y publicar las copias registradas. Tres datos apoyan esta lectura: ninguna otra multifunción toma el relevo, el escaneo cae en todas las máquinas a la vez y otras Ricoh siguen apareciendo hasta 2023.

Quedan dos matices que debemos tener en cuenta: El pliego no indica en qué despacho estaba cada máquina: sabemos que eran equipos del Congreso, pero no en qué planta ni en qué edificio. Además, la versión consultada es la de febrero de 2017, y los pliegos se volvieron a aprobar en abril ([BOCG-12-D-151](https://www.congreso.es/public_oficiales/L12/CONG/BOCG/D/BOCG-12-D-151.PDF)), así que conviene confirmar que los grupos de velocidad no cambiaron.

## Lo que los metadatos no pueden decir

Los metadatos sitúan los documentos en el tiempo y en la infraestructura de una organización, pero no en el mapa. Conviene tener presentes sus límites antes de sacar conclusiones:

- **No hay geolocalización.** Un PDF exportado desde Word no guarda coordenadas. Como mucho, una foto incrustada podría conservar el GPS del móvil que la tomó, y es poco habitual.
- **Author no es una persona.** Es el usuario configurado en Office: un equipo compartido o una plantilla heredada agrupan a varias personas bajo el mismo nombre.
- **No se ven todos los escaneos.** Si alguien escanea desde su ordenador con Acrobat, el PDF aparece como generado por Adobe y no por la multifunción. Las cifras de escaneo son, por tanto, un mínimo.
- **No todas las horas son locales.** Hay 407 documentos que registran la hora en UTC, y unos pocos tienen zonas horarias extranjeras.
- **El corpus tiene huecos.** Los años 2011 a 2013 están casi vacíos y 2025 solo llega hasta mayo.
- **Correlación no es causa.** Que el pico coincida con el confinamiento no explica por qué se produjo. Para eso hay que buscar en los datos un patrón que confirme o descarte cada explicación.

## Lecciones

**Para analistas.** Una gráfica sugiere; los datos confirman. En este análisis, lo que más aportó fue validar que los relojes eran fiables, buscar un patrón concreto que confirmara o descartara la explicación y contrastar los resultados con una fuente externa.

**Para organizaciones.** Cada PDF publicado cuenta algo de quien lo produce. Unas pocas medidas reducen mucho lo que se expone:

1. **Limpiar los metadatos antes de publicar**, con herramientas como mat2, o con exiftool seguido de una reescritura con qpdf. En los PDF, exiftool por sí solo deja recuperables los datos originales.
2. **Configurar un nombre de usuario genérico** en Office en los equipos que generan documentos públicos.
3. **Mantener el software actualizado**, porque las versiones sin soporte se ven desde fuera.
4. **No convertir documentos internos en servicios web de terceros**, sino con herramientas locales.
5. **Revisar el flujo de publicación completo**, incluido lo que el gestor de contenidos añade al subir un fichero.

## Cómo replicarlo

Todo el análisis se puede reproducir con herramientas libres en una máquina Linux:

| Paso | Herramienta |
| --- | --- |
| Extraer metadatos | exiftool (ver el comando completo debajo) |
| Explorar en terminal | jq |
| Estructura interna del PDF | qpdf, pdfinfo, pdfimages |
| Analizar y visualizar | Python, pandas, matplotlib y Jupyter |
| Contrastar | Portal de transparencia del Congreso, Plataforma de Contratación del Sector Público, BOE |

Para que los comandos de este artículo funcionen, el fichero de metadatos debe generarse con las fechas en formato ISO (opción `-d`), desde la carpeta de los PDF:

```bash
exiftool -json -r -d '%Y-%m-%dT%H:%M:%S%z' \
  -FileName -Author -Creator -CreatorTool -Producer -Language \
  -CreateDate -ModifyDate -DocumentID -InstanceID ./ > meta.json
```

## Fuentes

- Congreso de los Diputados: [adjudicación del contrato de reprografía, 2017](https://www.congreso.es/webpublica/ficherosportal/AdjSumRepr2017.pdf) y [formalización](https://www.congreso.es/webpublica/ficherosportal/FormSumRepr2017.pdf).
- Boletín Oficial de las Cortes Generales: [pliegos del contrato de reprografía, BOCG-12-D-109 (febrero de 2017)](https://www.congreso.es/public_oficiales/L12/CONG/BOCG/D/BOCG-12-D-109.PDF), con el pliego de prescripciones técnicas en las páginas 74–86.
- BOE: [formalización del contrato con Ricoh España, 2018](https://boe.es/boe/dias/2018/01/26/pdfs/BOE-B-2018-4406.pdf) y [licitación de reprografía de 2023](https://boe.es/boe/dias/2023/01/05/pdfs/BOE-B-2023-324.pdf).
- Congreso de los Diputados: [contratos menores del 3.er trimestre de 2015](https://www.congreso.es/gl/cem/contratmenor3t2015).
- Ricoh: fichas técnicas de la [MP C6004ex](https://www.ricoh-americalatina.com/en/products/pd/equipment/printers-and-copiers/multifunction-printers-copiers/mp-c6004ex-color-laser-multifunction-printer), la [MP C4504ex](https://www.ricoh-americalatina.com/es/products/pd/equipment/printers-and-copiers/multifunction-printers-copiers/mp-c4504ex-color-laser-multifunction-printer) y la [MP C3004ex](https://www.ricoh-americalatina.com/en/products/pd/equipment/printers-and-copiers/multifunction-printers-copiers/mp-c3004ex-color-laser-multifunction-printer).
