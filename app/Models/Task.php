<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Task extends Model
{
    use HasFactory;

    protected $fillable = [
        'title', 
        'description', 
        'category_id', 
        'due_date', 
        'is_completed', 
        'priority'
    ];
    
    protected $casts = [
        'due_date' => 'date',
        'is_completed' => 'boolean',
    ];
    
    public function category()
    {
        return $this->belongsTo(Category::class);
    }
}