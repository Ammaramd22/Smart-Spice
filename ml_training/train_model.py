import os
import pandas as pd
import tensorflow as tf
from tensorflow.keras.preprocessing.image import ImageDataGenerator
from tensorflow.keras.applications import MobileNetV2
from tensorflow.keras.layers import Dense, GlobalAveragePooling2D
from tensorflow.keras.models import Model

# 1. SETUP AND CONFIGURATION

CSV_FILE = 'data.csv' 
IMAGE_DIR = 'photos' # The folder where your images live


X_COLUMN = 'name_2'  
Y_COLUMN = 'Label'   

# 2. LOAD AND PREPARE DATA

print("Loading CSV...")
df = pd.read_csv(CSV_FILE)

# Create an Image Generator: scales pixels (0-1) and splits 20% for testing
datagen = ImageDataGenerator(rescale=1./255, validation_split=0.2)

print("Mapping Training Images...")
train_dataset = datagen.flow_from_dataframe(
    dataframe=df,
    directory=IMAGE_DIR,
    x_col=X_COLUMN,
    y_col=Y_COLUMN,
    subset="training",
    batch_size=32,
    seed=123,
    class_mode="categorical",
    target_size=(224, 224) # Required size for MobileNetV2
)

print("Mapping Validation Images...")
val_dataset = datagen.flow_from_dataframe(
    dataframe=df,
    directory=IMAGE_DIR,
    x_col=X_COLUMN,
    y_col=Y_COLUMN,
    subset="validation",
    batch_size=32,
    seed=123,
    class_mode="categorical",
    target_size=(224, 224)
)


# 3. BUILD THE AI MODEL

print("Building MobileNetV2 Architecture...")
# Load pre-trained MobileNetV2 (Edge AI optimized), excluding the final layer
base_model = MobileNetV2(input_shape=(224, 224, 3), include_top=False, weights='imagenet')
base_model.trainable = False # Freeze base model to save your laptop's CPU

# Add custom layers for your specific diseases
x = base_model.output
x = GlobalAveragePooling2D()(x)
x = Dense(128, activation='relu')(x)

# Automatically count how many unique diseases are in your dataset
num_classes = len(train_dataset.class_indices)
predictions = Dense(num_classes, activation='softmax')(x)

model = Model(inputs=base_model.input, outputs=predictions)

model.compile(optimizer='adam', 
              loss='categorical_crossentropy', 
              metrics=['accuracy'])


# 4. TRAIN THE MODEL

print("Starting training! This will take some time on a laptop CPU...")
# 5 passes through your dataset.
history = model.fit(train_dataset, validation_data=val_dataset, epochs=5)


# 5. EXPORT FOR FLUTTER APP (TFLITE)

print("Converting model to TensorFlow Lite format...")
converter = tf.lite.TFLiteConverter.from_keras_model(model)
tflite_model = converter.convert()

output_file = 'smart_spice_model.tflite'
with open(output_file, 'wb') as f:
    f.write(tflite_model)
    
print(f"SUCCESS! Model saved as '{output_file}'. Ready for Flutter integration!")