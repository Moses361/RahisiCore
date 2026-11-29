import {
  IsIn,
  IsOptional,
  IsString,
  Length,
  Matches,
} from 'class-validator';

export class CreateBusinessDto {
  @IsString()
  @Length(2, 120)
  name!: string;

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

  @IsOptional()
  @IsString()
  @Length(2, 60)
  @Matches(/^[a-z0-9]+(?:-[a-z0-9]+)*$/)
  slug?: string;
}
