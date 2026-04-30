<h1 align="center">⛓️ MicropaymentService - Contrato Inteligente Ethereum</h1>

Contrato inteligente que implementa un sistema de pagos proporcionales al consumo donde los usuarios depositan ETH por adelantado, consumen recursos en unidades, y el contrato automáticamente liquida pagos al proveedor y reembolsa el saldo no utilizado.
Este contrato es el corazón técnico de **FairPay**, un sistema blockchain de fondo que permite realizar pagos justos y por uso en ETH. Permite a usuarios:

1. **Realizar un depósito inicial** en ETH especificando un precio por unidad de servicio
2. **Consumir recursos** según sus necesidades (computación, API calls, etc.)
3. **Recibir reembolso automático** del ETH no utilizado cuando finaliza

Todo de forma **transparente**, **segura** y **sin intermediarios**: cada transacción es verificable en blockchain, los fondos nunca están bajo control centralizado, y los reembolsos se ejecutan automáticamente por el contrato inteligente.
## 📄 ¿Qué es este contrato?

**MicropaymentService** es un contrato Solidity 0.8.20 que implementa un patrón seguro de pagos por consumo. Resuelve el problema de cómo procesar pagos justos y automáticos cuando el consumo es variable y desconocido de antemano.

### El problema que resuelve:

- ❌ Sin contrato: Usuario debe predecir consumo exacto o acepta sobrepagos
- ❌ Sin contrato: No hay reembolso por consumo no utilizado
- ❌ Sin contrato: Requiere intermediario centralizado de confianza

### Cómo lo resuelve:

- ✅ Depósito en escrow con precio unitario configurable
- ✅ Oráculo reporta consumo real en tiempo real
- ✅ Contrato liquida automáticamente: Proveedor cobra uso real, Usuario recibe reembolso exacto
- ✅ Completamente descentralizado mediante Smart Contract

## 🛠️ Características técnicas

- **Sistema de sesiones de pago** - Una única sesión activa por despliegue con estado global (currentuser, deposit, unitprice, unitsconsumed, totalcost)
- **Validaciones estrictas** - Cada operación valida: acceso (modifiers), estado, disponibilidad de fondos
- **Non-reentrancy lock** - Mutex booleano `_entered` que previene ataques de reentrancia
- **Cierre de sesión atómico** - `_clearSession()` asegura limpieza completa de estado
- **Safe ETH transfers** - Patrón `call{value:}("")` con validación de retorno para prevenir fallidas
- **Roles de acceso** - owner, oracle, currentuser, serviceProvider con validaciones por modifier
- **Topup dinámico** - Usuario puede aumentar deposit sin interrumpir la sesión
- **Cancelación sin consumo** - Requiere `unitsconsumed == 0` para reembolso completo
- **Cierre de emergencia** - Oracle puede finalizar sesión si usuario no responde
- **Eventos indexables** - Todos los cambios importantes emiten eventos para auditoría blockchain

## 🏗️ Arquitectura

### Entidades principales

- **MicropaymentService** - Contrato inteligente central que gestiona todo el flujo
- **Oracle** - Dirección autorizada para reportar consumo de recursos
- **Service Provider** - Dirección que recibe los pagos por consumo
- **User** - Cualquier dirección que inicie una sesión de pago

### Flujo de operación

```
Usuario envía ETH → Inicia Sesión
                    ↓
              Sesión Activa
                    ↓
        Oracle reporta consumo
                    ↓
        Usuario topup (opcional)
                    ↓
        Usuario cierra sesión
                    ↓
  Fondos divididos: Proveedor + Reembolso Usuario
```

## 💻 Tecnologías

### Smart Contract

- **Solidity** 0.8.20
- **OpenZeppelin** (best practices)
- **ERC-20 compatible** - Seguridad en transferencias ETH
- **Non-reentrancy** - Protección contra ataques de reentrancia

### Desarrollo y Testing

- **Hardhat** - Framework de desarrollo Ethereum
- **Ethers.js** - Librería para interacción con contratos
- **Chai** - Framework de testing
- **Hardhat Ignition** - Despliegue de contratos

### Infraestructura

- **Sepolia Testnet** - Red de pruebas Ethereum
- **Infura** - Proveedor RPC
- **dotenv** - Gestión de variables de entorno

## 🗃️ Estructura del proyecto

```text
fairpay/
├── contracts/
│   └── MicropaymentService.sol      (Contrato principal)
├── scripts/
│   └── deploy.js                    (Script de despliegue)
├── test/
│   └── Lock.js                      (Tests básicos)
├── ignition/
│   └── modules/
│       └── Lock.js                  (Módulo Ignition)
├── artifacts/                       (Compilados y ABIs)
├── hardhat.config.js                (Configuración Hardhat)
├── package.json                     (Dependencias)
├── .env.example                     (Variables de entorno)
└── README.md                        (Este archivo)
```

## 🔧 Funciones principales

### Operaciones de sesión

- **`StartSession(uint256 _unitPrice)`** - Inicia una nueva sesión con depósito y precio unitario
- **`ReportUsage(uint256 units)`** - Oracle reporta consumo de unidades (solo acceso oráculo)
- **`addDeposit()`** - Usuario agrega más ETH al depósito durante la sesión
- **`CloseSession()`** - Usuario cierra sesión y recibe reembolso del saldo no usado
- **`CancelSession()`** - Usuario cancela sesión sin consumo (reembolso total)
- **`emergencyCloseSession()`** - Oracle cierra sesión en caso de emergencia

### Funciones administrativas

- **`pause()`** - Pausar operaciones del contrato (solo owner)
- **`unpause()`** - Reanudar operaciones (solo owner)
- **`updateOracle(address newOracle)`** - Actualizar dirección del oráculo
- **`updateServiceProvider(address newProvider)`** - Actualizar dirección del proveedor
- **`updateMinDeposit(uint256 newMinDeposit)`** - Actualizar depósito mínimo
- **`emergencyWithdraw(address to, uint256 amount)`** - Retiro de emergencia

### Funciones de consulta

- **`getSessionInfo()`** - Obtiene estado completo de la sesión activa
- **`getStats()`** - Total de sesiones, ganancias y balance del contrato
- **`canConsumeUnits(uint256 units)`** - Verifica si el depósito alcanza para más consumo
- **`calculateCost(uint256 units)`** - Calcula costo de consumo sin modificar estado
- **`hasActiveSession()`** - Verifica si hay sesión activa

## 🪪 Requisitos

- **Node.js** 18.0.0 o superior
- **npm** 9.0.0 o superior
- **MetaMask** o wallet compatible (para testnet Sepolia)
- **Sepolia ETH** para testing (obtén en faucet)

## ⚙️ Configuración de variables de entorno

Crear archivo `.env` en la raíz del proyecto (basarse en `.env.example`):

```env
# Infura API key para RPC de Sepolia
INFURA_API_KEY=https://sepolia.infura.io/v3/YOUR_INFURA_KEY

# Private key de la wallet que deployará (sin 0x)
PRIVATE_KEY=your_private_key_here

# Dirección del oráculo (quien reporta consumo)
ORACLE_ADDRESS=0x...

# Dirección del proveedor de servicios (quien recibe pagos)
SERVICE_PROVIDER_ADDRESS=0x...
```

## ⬇️ Instalación

```bash
# 1. Clonar el repositorio
git clone https://github.com/tu-usuario/fairpay.git
cd fairpay

# 2. Instalar dependencias
npm install

# 3. Compilar contratos
npx hardhat compile

# 4. Verificar estructura
npx hardhat ignition status ./ignition/modules/Lock.js
```

## 📟 Desarrollo local

```bash
# Compilar contratos
npx hardhat compile

# Ejecutar tests
npx hardhat test

# Iniciar nodo local
npx hardhat node

# Deploy en Sepolia testnet
npx hardhat ignition deploy ./ignition/modules/Lock.js --network sepolia

# Verificar gas estimado
REPORT_GAS=true npx hardhat test
```

## 🚀 Despliegue en Sepolia

```bash
# 1. Asegurar que .env está configurado correctamente
# 2. Ejecutar script de despliegue
node scripts/deploy.js

# Output esperado:
# Contrato desplegado en: 0x...
```

## 📊 Flujo de transacciones

### Inicio de sesión
1. Usuario llama `StartSession{value: 1 ETH}(unitPrice: 0.01 ETH)`
2. Contrato valida depósito ≥ minDeposit
3. Contrato valida depósito ≥ unitPrice
4. Sesión activada con estado inicial

### Durante la sesión
1. Oracle reporta consumo: `ReportUsage(units: 100)`
2. Contrato calcula costo: 100 * 0.01 ETH = 1 ETH
3. Contrato valida que totalCost ≤ deposit
4. Consumo registrado acumulativamente
5. Usuario puede llamar `addDeposit{value: X}()` para aumentar saldo

### Cierre de sesión
1. Usuario llama `CloseSession()`
2. Contrato calcula reembolso: deposit - totalCost
3. Contrato transfiere a Proveedor: totalCost
4. Contrato transfiere a Usuario: refund
5. Sesión finalizada, estadísticas actualizadas

## 🔐 Seguridad

### Protecciones implementadas

- **Non-reentrancy lock** - Mutex global contra ataques de reentrancia
- **Access control** - Roles definidos (owner, oracle, user, provider)
- **Input validation** - Validación de parámetros en cada función
- **Balance checks** - Verificación de fondos antes de transferencias
- **Pause mechanism** - Capacidad de pausar en emergencias
- **Safe transfer pattern** - `call{value:}("")` con validación de retorno
- **State clearing** - Limpieza completa de sesión después de cierre

### Validaciones críticas

- Sesión no puede iniciarse si hay otra activa
- Solo el usuario actual puede cerrar su sesión
- Solo el oráculo puede reportar consumo
- El consumo no puede exceder el depósito
- Cancelación solo sin consumo previo

## 📈 Estados y transiciones

```
┌─────────────────┐
│   No Session    │
└────────┬────────┘
         │ StartSession()
         ↓
┌─────────────────┐
│  Session Active │
└────────┬────────┘
         │
    ┌────┴─────────────┐
    │                  │
    ↓ ReportUsage()    ↓ addDeposit()
 (acumula)         (aumenta saldo)
    │                  │
    └────┬─────────────┘
         │
    ┌────┴──────────────┐
    │                   │
    ↓ CloseSession()    ↓ CancelSession()
    │ (con consumo)     │ (sin consumo)
    │                   │
┌─────────────────────────────────┐
│  Session Finalized              │
│  (Pagos procesados)             │
└─────────────────────────────────┘
```

## 📋 Eventos del contrato

El contrato emite los siguientes eventos (indexables en exploradores como Etherscan):

```solidity
// Sesión iniciada
event SessionStarted(address indexed user, uint256 deposit, uint256 unitPrice, uint256 timestamp, string message);

// Consumo reportado
event UsageReported(uint256 unitsAdded, uint256 totalUnitsConsumed, uint256 totalCost, uint256 timestamp, string message);

// Sesión cerrada (normal o emergencia)
event SessionClosed(address indexed user, uint256 totalCost, uint256 refund, uint256 providerEarnings, uint256 timestamp, string message);

// Sesión cancelada
event SessionCancelled(address indexed user, uint256 refundAmount, uint256 timestamp, string message);

// Cambios administrativos
event OracleUpdated(address indexed oldOracle, address indexed newOracle);
event ServiceProviderUpdated(address indexed oldProvider, address indexed newProvider);
event MinDepositUpdated(uint256 oldMinDeposit, uint256 newMinDeposit);
event DepositToppedUp(address indexed user, uint256 amount, uint256 newDeposit);

// Control del contrato
event Paused(address indexed by);
event Unpaused(address indexed by);
```

## 🧪 Testing

El proyecto incluye tests para validar:

- Despliegue correcto
- Depósito y validaciones
- Reporteo de uso
- Cálculo de costos
- Reembolsos
- Control de acceso
- Reentrancia
- Manejo de emergencias

Para ejecutar:
```bash
npx hardhat test
```

## 📱 Interacción con el contrato

### Usando ethers.js (Node.js)

```javascript
const hre = require("hardhat");

async function main() {
  const contractAddress = "0x..."; // Tu dirección de despliegue
  const contract = await hre.ethers.getContractAt("MicropaymentService", contractAddress);
  
  // Obtener estado de sesión
  const sessionInfo = await contract.getSessionInfo();
  console.log("Sesión activa:", sessionInfo[6]);
  
  // Obtener estadísticas
  const stats = await contract.getStats();
  console.log("Total de sesiones:", stats[0]);
  console.log("Ganancias totales:", stats[1]);
}

main().catch(console.error);
```

### Usando web3.py (Python)

```python
from web3 import Web3

# Conectar a Sepolia
w3 = Web3(Web3.HTTPProvider("https://sepolia.infura.io/v3/YOUR_KEY"))

# Obtener contrato
contract = w3.eth.contract(address="0x...", abi=contract_abi)

# Consultar estado
session = contract.functions.getSessionInfo().call()
print(f"Usuario actual: {session[0]}")
print(f"Depósito: {w3.from_wei(session[1], 'ether')} ETH")
```

## 🐛 Troubleshooting

### Error: "Deposito < minimo"
- El depósito enviado es menor al mínimo. Verifica `minDeposit` y aumenta el valor de transacción.

### Error: "Deposito insuficiente para 1 unidad"
- El depósito es menor que el precio unitario. Envía más ETH o negocia un unitPrice menor.

### Error: "Ya hay una sesion activa"
- Hay una sesión abierta. Ciérrala o cancélala antes de iniciar una nueva.

### Error: "Costo excede deposito"
- El consumo reportado excede el depósito. Aumenta con `addDeposit()`.

### Error: "No hay sesion activa"
- Intenta operar sin sesión activa. Inicia una con `StartSession()`.

## 📚 Referencias técnicas

- [Documentación Solidity 0.8.20](https://docs.soliditylang.org/en/v0.8.20/)
- [Hardhat Documentation](https://hardhat.org/docs)
- [Ethers.js Documentation](https://docs.ethers.org/)
- [OpenZeppelin Contracts](https://docs.openzeppelin.com/contracts/)
- [Ethereum Development Documentation](https://ethereum.org/en/developers/)

## 🤝 Contribuir

Las contribuciones son bienvenidas. Por favor:

1. Fork el proyecto
2. Crea una rama para tu feature (`git checkout -b feature/amazing-feature`)
3. Commit tus cambios (`git commit -m 'Add amazing feature'`)
4. Push a la rama (`git push origin feature/amazing-feature`)
5. Abre un Pull Request

## ⚠️ Disclaimer

Este código se proporciona "tal como está" sin garantías. Los contratos inteligentes son código que controla fondos. Antes de desplegar en mainnet:

- Realizar auditoría de seguridad profesional
- Testear exhaustivamente en testnet
- Utilizar cantidades pequeñas inicialmente
- Considerar seguros en contratos (cover protocols)

---

<h3 align="center">Desarrollo para Hackathon 2025 | Powered by Hardhat & Ethereum</h3>
