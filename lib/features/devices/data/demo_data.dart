import '../domain/device.dart';

/// Sample household shown ONLY in clearly labelled demo mode.
const demoDevices = <Device>[
  Device(id: 'demo-ac', name: 'Air conditioner (demo)', category: DeviceCategory.airConditioner, watts: 1500, dailyHours: 9, monthlyDays: 30, quantity: 1),
  Device(id: 'demo-fridge', name: 'Refrigerator (demo)', category: DeviceCategory.refrigerator, watts: 150, dailyHours: 24, monthlyDays: 30, quantity: 1),
  Device(id: 'demo-tv', name: 'Television (demo)', category: DeviceCategory.television, watts: 100, dailyHours: 5, monthlyDays: 30, quantity: 1),
  Device(id: 'demo-wash', name: 'Washing machine (demo)', category: DeviceCategory.washingMachine, watts: 500, dailyHours: 1, monthlyDays: 12, quantity: 1),
  Device(id: 'demo-light', name: 'Lighting (demo)', category: DeviceCategory.lighting, watts: 10, dailyHours: 6, monthlyDays: 30, quantity: 8),
  Device(id: 'demo-heater', name: 'Water heater (demo)', category: DeviceCategory.waterHeater, watts: 2000, dailyHours: 2, monthlyDays: 30, quantity: 1),
];
