import { IsOptional, IsString, IsUUID, MaxLength } from 'class-validator';

export class CreateStocktakeDto {
  @IsUUID()
  branchId!: string;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  notes?: string;
}
