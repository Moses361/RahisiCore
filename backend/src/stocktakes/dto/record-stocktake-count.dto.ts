import { Type } from 'class-transformer';
import { IsNumber, Max, Min } from 'class-validator';

export class RecordStocktakeCountDto {
  @Type(() => Number)
  @IsNumber({ maxDecimalPlaces: 3 })
  @Min(0)
  @Max(999999999)
  countedQuantity!: number;
}
