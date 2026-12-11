# Trabajo por integrante · Prácticas 9-12

**José Luis Villanueva Morales** · Boleta 2024630016 · Grupo 3CV2

## Consulta 1

**Pregunta:** ¿Qué estudiantes tienen un promedio mayor al promedio de su propia selección? 

SELECT e.boleta, e.nombre, e.apellido_paterno, e.id_seleccion, e.promedio
FROM estudiante e
WHERE e.promedio > (SELECT AVG(e2.promedio) FROM estudiante e2
                    WHERE e2.id_seleccion = e.id_seleccion)
ORDER BY e.id_seleccion, e.promedio DESC, e.boleta;
```

```text
Álgebra extendida:
P ← ρ s, media (γ id_seleccion; AVG(promedio) (estudiante))
π boleta, nombre, apellido_paterno, id_seleccion, promedio (estudiante ⨝ id_seleccion = s ∧ promedio > media P)
```

**Resultado:**

```text
   boleta   |  nombre   | apellido_paterno | id_seleccion | promedio 
------------+-----------+------------------+--------------+----------
 2022630178 | Adrián    | Sánchez          |            1 |     8.80
 2023630040 | Karla     | Torres           |            1 |     8.49
 2023630506 | Pablo     | Cortés           |            1 |     7.99
 2022630544 | Frida     | Navarro          |            2 |     8.70
 2022630308 | Alejandra | Vargas           |            2 |     8.39
 2022630270 | Carlos    | Soto             |            2 |     8.36
 2022630368 | Mariana   | González         |            3 |     8.70
 2022630342 | José      | Soto             |            3 |     8.25
 2022630525 | Sergio    | Moreno           |            3 |     8.11
 2022630296 | Jorge     | Pérez            |            3 |     7.62
 2022630259 | Mariana   | Herrera          |            4 |     9.42
 2022630878 | Miguel    | Cruz             |            4 |     8.66
 2022630836 | Camila    | López            |            4 |     8.59
 2022630395 | Gael      | Medina           |            4 |     8.47
 2022630962 | Carlos    | Soto             |            4 |     8.45
 2022630290 | Frida     | Chávez           |            5 |     8.24
 2022630543 | Sofía     | Guerrero         |            5 |     8.24
 2023630102 | Gael      | Chávez           |            5 |     8.15
 2022630434 | Adrián    | Moreno           |            5 |     8.07
(19 rows)
```

## Consulta 2

* ¿Qué estudiantes no tenían ningún documento médico vigente al 10 de diciembre de 2026?

SELECT e.boleta, e.nombre, e.apellido_paterno
FROM estudiante e
WHERE NOT EXISTS (SELECT 1 FROM documento_medico d
                  WHERE d.boleta = e.boleta
                    AND d.fecha_vencimiento >= DATE '2026-12-10')
ORDER BY e.boleta;
```

```text
Cálculo de tuplas:
{ e.boleta, e.nombre, e.apellido_paterno | estudiante(e) ∧
  ¬∃d (documento_medico(d) ∧ d.boleta = e.boleta ∧ d.fecha_vencimiento ≥ '2026-12-10') }
```

Resultado:

```text
boleta   |  nombre   | apellido_paterno 
------------+-----------+------------------
 2022630219 | Gael      | Campos
 2022630259 | Mariana   | Herrera
 2022630482 | Daniel    | González
 2022630592 | Camila    | Ríos
 2022630878 | Miguel    | Cruz
 2022630912 | Mariana   | Estrada
 2023630102 | Gael      | Chávez
 2023630236 | Fernanda  | Aguilar
 2023630511 | Alejandra | Vargas
(9 rows)
```

## Consulta 3

 ¿Qué estudiantes tienen una solicitud de justificante autorizada para una competencia?


SELECT e.boleta, e.nombre, e.apellido_paterno, a.fecha, a.lugar
FROM estudiante e
JOIN solicitud_justificante s ON s.boleta = e.boleta
JOIN actividad_deportiva a ON a.id_seleccion = s.id_seleccion
                          AND a.num_actividad = s.num_actividad
WHERE s.estado = 'autorizada' AND a.tipo_actividad = 'competencia'
ORDER BY a.fecha, e.boleta;
```


Álgebra:
S ← π boleta, id_seleccion, num_actividad (σ estado = 'autorizada' (solicitud_justificante))
C ← π id_seleccion, num_actividad, fecha, lugar (σ tipo_actividad = 'competencia' (actividad_deportiva))
π boleta, nombre, apellido_paterno, fecha, lugar (estudiante ⨝ S ⨝ C)
```

Resultado:

```text
boleta   |  nombre   | apellido_paterno |   fecha    |          lugar           
------------+-----------+------------------+------------+--------------------------
 2023630511 | Alejandra | Vargas           | 2026-12-19 | Estadio Wilfrido Massieu
(1 row)
```

## Disparador explicado: `trg_telemerg_distinto`

Evita que un estudiante registre su propio teléfono como contacto de emergencia, porque en una emergencia no serviría para avisar a otra persona.

Se ejecuta `BEFORE INSERT OR UPDATE` en `estudiante_telefono_emergencia`, una vez por fila. La función busca en `estudiante` a la persona con la misma boleta (`NEW.boleta`) y compara su teléfono con el nuevo (`NEW.telefono`). Si son iguales, lanza un error y la fila no se guarda; si son distintos, `RETURN NEW` deja continuar la operación.

Un `CHECK` no basta porque la regla compara datos de dos tablas. Limitación: solo vigila la tabla de teléfonos de emergencia; si después se cambia `estudiante.telefono`, este disparador no se activa.
