import {
  IsIn,
  IsOptional,
  IsString,
  Length,
} from 'class-validator';

export class UpdateBusinessDto {
  @IsOptional()
  @IsString()
  @Length(2, 120)
  name?: string;

  @IsOptional()
  @IsIn([
    'GENERAL',
    'AGROVET',
    'PHARMACY',
    'HARDWARE',
    'MOTORCYCLE_SPARES',
    'PROPERTY_RENTALS',
    'RETAIL',
  ])
  industry?: string;
}
