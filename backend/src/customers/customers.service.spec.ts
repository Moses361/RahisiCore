import { Test, TestingModule } from '@nestjs/testing';
import { ForbiddenException, NotFoundException } from '@nestjs/common';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { CustomersService } from './customers.service.js';
import { PrismaService } from '../prisma/prisma.service.js';

describe('CustomersService', () => {
  let service: CustomersService;

  const prisma = {
    businessMembership: {
      findFirst: vi.fn(),
    },
    customer: {
      create: vi.fn(),
      findMany: vi.fn(),
      findFirst: vi.fn(),
      update: vi.fn(),
    },
  };

  const manager = {
    userId: 'user-1',
    businessId: 'business-1',
    isActive: true,
    role: 'MANAGER',
  };

  const customer = {
    id: 'customer-1',
    businessId: 'business-1',
    name: 'Jane Doe',
    phone: '0712345678',
    email: 'jane@example.com',
    address: null,
    notes: null,
    isActive: true,
  };

  beforeEach(async () => {
    vi.resetAllMocks();

    const module: TestingModule = await Test.createTestingModule({
      providers: [
        CustomersService,
        { provide: PrismaService, useValue: prisma },
      ],
    }).compile();

    service = module.get<CustomersService>(CustomersService);
  });

  it('rejects users without active business membership', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(null);

    await expect(
      service.findAll('user-1', 'business-1'),
    ).rejects.toThrow(NotFoundException);
  });

  it('allows business members to list customers', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(manager);
    prisma.customer.findMany.mockResolvedValue([customer]);

    const result = await service.findAll('user-1', 'business-1');

    expect(result).toEqual([customer]);
    expect(prisma.customer.findMany).toHaveBeenCalledWith({
      where: { businessId: 'business-1' },
      orderBy: { name: 'asc' },
    });
  });

  it('searches customers by name, phone and email', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(manager);
    prisma.customer.findMany.mockResolvedValue([customer]);

    await service.findAll('user-1', 'business-1', ' Jane ');

    expect(prisma.customer.findMany).toHaveBeenCalledWith({
      where: {
        businessId: 'business-1',
        OR: [
          { name: { contains: 'Jane', mode: 'insensitive' } },
          { phone: { contains: 'Jane', mode: 'insensitive' } },
          { email: { contains: 'Jane', mode: 'insensitive' } },
        ],
      },
      orderBy: { name: 'asc' },
    });
  });

  it('prevents cashiers from creating customers', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue({
      ...manager,
      role: 'CASHIER',
    });

    await expect(
      service.create('user-1', 'business-1', { name: 'Jane Doe' }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('creates customers and normalizes contact details', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(manager);
    prisma.customer.create.mockResolvedValue(customer);

    await service.create('user-1', 'business-1', {
      name: ' Jane Doe ',
      phone: ' 0712345678 ',
      email: ' JANE@EXAMPLE.COM ',
      address: ' Nairobi ',
      notes: ' Regular customer ',
    });

    expect(prisma.customer.create).toHaveBeenCalledWith({
      data: {
        businessId: 'business-1',
        name: 'Jane Doe',
        phone: '0712345678',
        email: 'jane@example.com',
        address: 'Nairobi',
        notes: 'Regular customer',
      },
    });
  });

  it('finds a customer within the requested business', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(manager);
    prisma.customer.findFirst.mockResolvedValue(customer);

    const result = await service.findOne(
      'user-1',
      'business-1',
      'customer-1',
    );

    expect(result).toEqual(customer);
    expect(prisma.customer.findFirst).toHaveBeenCalledWith({
      where: { id: 'customer-1', businessId: 'business-1' },
    });
  });

  it('does not expose customers belonging to another business', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(manager);
    prisma.customer.findFirst.mockResolvedValue(null);

    await expect(
      service.findOne('user-1', 'business-1', 'foreign-customer'),
    ).rejects.toThrow(NotFoundException);
  });

  it('prevents staff from updating customers', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue({
      ...manager,
      role: 'CASHIER',
    });

    await expect(
      service.update('user-1', 'business-1', 'customer-1', {
        name: 'Updated Name',
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('updates customers and normalizes supplied values', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(manager);
    prisma.customer.findFirst.mockResolvedValue(customer);
    prisma.customer.update.mockResolvedValue(customer);

    await service.update('user-1', 'business-1', 'customer-1', {
      name: ' Updated Jane ',
      email: ' JANE@EXAMPLE.COM ',
      phone: ' ',
      isActive: false,
    });

    expect(prisma.customer.update).toHaveBeenCalledWith({
      where: { id: 'customer-1' },
      data: {
        name: 'Updated Jane',
        email: 'jane@example.com',
        phone: null,
        isActive: false,
      },
    });
  });

  it('refuses to update a missing or foreign customer', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(manager);
    prisma.customer.findFirst.mockResolvedValue(null);

    await expect(
      service.update('user-1', 'business-1', 'foreign-customer', {
        name: 'Updated Name',
      }),
    ).rejects.toThrow(NotFoundException);

    expect(prisma.customer.update).not.toHaveBeenCalled();
  });
});
