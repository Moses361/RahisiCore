import {
  ArrayMinSize,
  IsArray,
  IsBoolean,
  IsNumber,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
  ValidateNested,
} from 'class-validator';
import { Type } from 'class-transformer';

export class ReceiveStockTransferItemDto {
  @IsUUID()
  itemId!: string;

  // This is the additional quantity received in this receipt,
  // not the cumulative quantity.
  @Type(() => Number)
  @IsNumber({ maxDecimalPlaces: 3 })
  @Min(0.001)
  @Max(999999999)
  quantity!: number;
}

export class ReceiveStockTransferDto {
  @IsArray()
  @ArrayMinSize(1)
  @ValidateNested({ each: true })
  @Type(() => ReceiveStockTransferItemDto)
  items!: ReceiveStockTransferItemDto[];

  @IsOptional()
  @IsBoolean()
  finalize?: boolean;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  notes?: string;
}
