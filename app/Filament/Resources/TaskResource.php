<?php

namespace App\Filament\Resources;

use App\Filament\Resources\TaskResource\Pages;
use App\Filament\Resources\TaskResource\RelationManagers;
use App\Models\Task;
use App\Models\Category;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;

class TaskResource extends Resource
{
    protected static ?string $model = Task::class;

    protected static ?string $navigationIcon = 'heroicon-o-clipboard-document-check';

    public static function form(Form $form): Form
    {
        return $form
            ->schema([
                Forms\Components\TextInput::make('title')
                    ->required()
                    ->maxLength(255)
                    ->label('Título'),
                    
                Forms\Components\Textarea::make('description')
                    ->rows(3)
                    ->label('Descripción'),
                    
                Forms\Components\Select::make('category_id')
                    ->relationship('category', 'name')
                    ->required()
                    ->searchable()
                    ->preload()
                    ->label('Categoría'),
                    
                Forms\Components\DatePicker::make('due_date')
                    ->label('Fecha límite'),
                    
                Forms\Components\Select::make('priority')
                    ->options([
                        1 => 'Baja',
                        2 => 'Media', 
                        3 => 'Alta',
                    ])
                    ->required()
                    ->label('Prioridad'),
                    
                Forms\Components\Toggle::make('is_completed')
                    ->label('Completada'),
            ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('title')
                    ->searchable()
                    ->sortable()
                    ->label('Título'),
                    
                Tables\Columns\TextColumn::make('category.name')
                    ->label('Categoría')
                    ->sortable(),
                    
                Tables\Columns\IconColumn::make('is_completed')
                    ->label('Completada')
                    ->boolean()
                    ->sortable(),
                    
                Tables\Columns\TextColumn::make('due_date')
                    ->label('Fecha límite')
                    ->date()
                    ->sortable(),
                    
                Tables\Columns\TextColumn::make('priority')
                    ->formatStateUsing(fn (int $state): string => match ($state) {
                        1 => 'Baja',
                        2 => 'Media',
                        3 => 'Alta',
                    })
                    ->badge()
                    ->color(fn (int $state): string => match ($state) {
                        1 => 'success',
                        2 => 'warning', 
                        3 => 'danger',
                    })
                    ->label('Prioridad'),
            ])
            ->filters([
                Tables\Filters\SelectFilter::make('category')
                    ->relationship('category', 'name')
                    ->label('Categoría'),
                    
                Tables\Filters\Filter::make('is_completed')
                    ->label('Solo completadas')
                    ->query(fn ($query) => $query->where('is_completed', true)),
                    
                Tables\Filters\Filter::make('high_priority')
                    ->label('Alta prioridad')
                    ->query(fn ($query) => $query->where('priority', 3)),
            ])
            ->actions([
                Tables\Actions\EditAction::make(),
                Tables\Actions\DeleteAction::make(),
            ])
            ->bulkActions([
                Tables\Actions\BulkActionGroup::make([
                    Tables\Actions\DeleteBulkAction::make(),
                ]),
            ]);
    }

    public static function getRelations(): array
    {
        return [
            //
        ];
    }

    public static function getPages(): array
    {
        return [
            'index' => Pages\ListTasks::route('/'),
            'create' => Pages\CreateTask::route('/create'),
            'edit' => Pages\EditTask::route('/{record}/edit'),
        ];
    }
}