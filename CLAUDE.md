# EnzoCoin (ENZO) — proyecto de aprendizaje

Token ERC-20 construido desde cero con Foundry + OpenZeppelin. El usuario está
aprendiendo Solidity, así que la calidad de la explicación pesa tanto como la
del código.

## Stack

- **Foundry** 1.7.1 (binarios Windows nativos, `%USERPROFILE%\.foundry\bin`)
- **OpenZeppelin Contracts** v5.6.1 (`lib/openzeppelin-contracts`, instalado como submódulo)
- **forge-std** v1.16.1
- **Solidity** 0.8.x (solc 0.8.35 lo gestiona forge automáticamente)
- Remapping clave: `@openzeppelin/contracts/=lib/openzeppelin-contracts/contracts/`

## Reglas de trabajo

Estas reglas las pidió el usuario y las cumples en cada cambio al contrato o a los tests:

1. **Función por función.** No escribas el contrato entero de golpe. Añade UNA función
   (o un grupo mínimo coherente, p. ej. constructor + metadatos), para y deja al
   usuario revisarla antes de seguir.

2. **Explica el porqué de cada decisión.** Cada elección — herencia vs. composición,
   `internal` vs. `public`, qué versión de OZ, por qué `_mint` en el constructor,
   por qué un evento, qué hace `virtual`/`override` — viene acompañada de una
   frase corta que justifique el motivo. El usuario aprende del razonamiento,
   no del resultado.

3. **Un test por cada función.** Cada función pública/externa nueva añade su test
   en `test/`. Como mínimo: el happy path. Cuando aplique, añade también el caso
   de error (`vm.expectRevert`) y un caso límite (overflow, zero address, balance
   insuficiente). El test va en el mismo paso que la función, no "después".

4. **Señala riesgos de seguridad.** Cuando una función toque algo sensible
   (autorización, transferencias, mint/burn, allowances, llamadas externas,
   reentrancy, integer overflow, front-running), nómbralo explícitamente con
   un comentario `// SECURITY:` corto en el sitio, y resúmelo en la respuesta
   con el patrón **Riesgo:** / **Mitigación:**.

## Cómo trabajar

- Antes de añadir cada función, di qué vas a hacer y por qué. Espera confirmación
  si la decisión no es obvia.
- Comando para correr tests: `forge test -vv` (más verbosidad: `-vvv`, `-vvvv`).
- Comando para compilar: `forge build`.
- El contrato vive en `src/EnzoCoin.sol`. Su test en `test/EnzoCoin.t.sol`.
- Borra los ejemplos `Counter.sol` / `Counter.t.sol` / `Counter.s.sol` cuando
  empieces a escribir el contrato real — son del template, no son nuestros.

## Lo que NO hagas

- No metas funcionalidad que el usuario no haya pedido (mint público, pausable,
  ownable, permit, etc.). Cada extensión se discute antes de añadirse.
- No copies código de OpenZeppelin a mano: hereda de los contratos de la librería.
- No "limpies" cosas alrededor del cambio. Tocas lo que toca esa función y nada más.
