import processing.video.*;
import java.util.ArrayList;

ArrayList<Warper> warpers = new ArrayList<Warper>();
int selectedWarperIndex = -1;
boolean showHandles = true;

int cols = 20;  // Mesh resolution
int rows = 15;

void setup() {
  size(1200, 800, P2D);
  
  // Add the first plane by default
  addNewWarper();
  selectedWarperIndex = 0;
  
  println("Keys:");
  println("- P: Add new plane");
  println("- S: Select next plane");
  println("- I: Load IMAGE for selected plane (or click on plane)");
  println("- V: Load VIDEO (MP4) for selected plane");
  println("- H: Toggle hide/show handles");
}

void draw() {
  background(30);
  
  // Render all warpers' meshes
  for (Warper w : warpers) {
    w.renderMesh();
  }
  
  // Render handles if visible (only for selected warper)
  if (showHandles && selectedWarperIndex >= 0) {
    warpers.get(selectedWarperIndex).renderHandles();
  }
  
  // Status text
  fill(200);
  textSize(16);
  textAlign(LEFT, TOP);
  text("Planes: " + warpers.size() + " | Selected: " + (selectedWarperIndex + 1) + " | Handles: " + (showHandles ? "Visible" : "Hidden"), 10, 10);
}

void keyPressed() {
  if (key == 'p' || key == 'P') {
    addNewWarper();
    selectedWarperIndex = warpers.size() - 1;  // Select the new one
  } else if (key == 's' || key == 'S') {
    if (warpers.size() > 0) {
      selectedWarperIndex = (selectedWarperIndex + 1) % warpers.size();
    }
  } else if (key == 'h' || key == 'H') {
    showHandles = !showHandles;
  } else if ((key == 'i' || key == 'I') && selectedWarperIndex >= 0) {
    selectInput("Choose an image for plane " + (selectedWarperIndex + 1), "imageSelected");
  } else if ((key == 'v' || key == 'V') && selectedWarperIndex >= 0) {
    selectInput("Choose an MP4 video for plane " + (selectedWarperIndex + 1), "videoSelected");
  }
}

void imageSelected(File selection) {
  if (selection != null && selectedWarperIndex >= 0) {
    Warper w = warpers.get(selectedWarperIndex);
    w.setImage(selection.getAbsolutePath());
  }
}

void videoSelected(File selection) {
  if (selection != null && selectedWarperIndex >= 0) {
    Warper w = warpers.get(selectedWarperIndex);
    w.setVideo(selection.getAbsolutePath());
  }
}

void mousePressed() {
  if (showHandles && selectedWarperIndex >= 0) {
    if (warpers.get(selectedWarperIndex).mousePressed()) {
      return;  // If corner grabbed, exit
    }
  }
  
  // Check if click is inside any quad for image load
  for (int i = 0; i < warpers.size(); i++) {
    Warper w = warpers.get(i);
    if (w.isPointInQuad(mouseX, mouseY)) {
      selectedWarperIndex = i;  // Select it
      selectInput("Choose an image for plane " + (i + 1), "imageSelected");
      return;
    }
  }
}

void mouseDragged() {
  if (showHandles && selectedWarperIndex >= 0) {
    warpers.get(selectedWarperIndex).mouseDragged();
  }
}

void mouseReleased() {
  if (selectedWarperIndex >= 0) {
    warpers.get(selectedWarperIndex).mouseReleased();
  }
}

void movieEvent(Movie m) {
  m.read();
}

// Helper to add a new warper with offset position
void addNewWarper() {
  float w = 400 + random(-100, 100);  // Random size/offset for variety
  float h = 300 + random(-100, 100);
  float left = (width - w)/2 + random(-200, 200);
  float top  = (height - h)/2 + random(-100, 100);
  
  Warper newW = new Warper(this, left, top, w, h);
  warpers.add(newW);
}

// Warper class for each plane
class Warper {
  PApplet parent;
  PImage img;
  Movie vid;
  boolean isVideo = false;
  PImage placeholder;  // Grid if no media
  
  float[] dstX = new float[4];
  float[] dstY = new float[4];
  float[] srcX = {0, 1, 1, 0};  // Normalized 0-1
  float[] srcY = {0, 0, 1, 1};
  
  int selectedCorner = -1;
  float dragOffsetX, dragOffsetY;
  
  Warper(PApplet p, float left, float top, float w, float h) {
    parent = p;
    dstX[0] = left;         dstY[0] = top;
    dstX[1] = left + w;     dstY[1] = top;
    dstX[2] = left + w;     dstY[2] = top + h;
    dstX[3] = left;         dstY[3] = top + h;
    
    placeholder = createGridTexture(512, 512, 32);
  }
  
  void setImage(String path) {
    img = loadImage(path);
    if (img != null) {
      isVideo = false;
      vid = null;
    }
  }
  
  void setVideo(String path) {
    if (vid != null) vid.stop();
    vid = new Movie(parent, path);
    vid.loop();
    vid.play();
    isVideo = true;
    img = null;
  }
  
  void renderMesh() {
    PImage tex = getTexture();
    if (tex == null) return;
    
    noStroke();
    beginShape(QUADS);
    texture(tex);
    
    for (int iy = 0; iy < rows; iy++) {
      float v0 = map(iy, 0, rows, 0, 1);
      float v1 = map(iy+1, 0, rows, 0, 1);
      
      for (int ix = 0; ix < cols; ix++) {
        float u0 = map(ix, 0, cols, 0, 1);
        float u1 = map(ix+1, 0, cols, 0, 1);
        
        float x0 = lerp(lerp(dstX[0], dstX[1], u0), lerp(dstX[3], dstX[2], u0), v0);
        float x1 = lerp(lerp(dstX[0], dstX[1], u1), lerp(dstX[3], dstX[2], u1), v0);
        float x2 = lerp(lerp(dstX[0], dstX[1], u0), lerp(dstX[3], dstX[2], u0), v1);
        float x3 = lerp(lerp(dstX[0], dstX[1], u1), lerp(dstX[3], dstX[2], u1), v1);
        
        float y0 = lerp(lerp(dstY[0], dstY[1], u0), lerp(dstY[3], dstY[2], u0), v0);
        float y1 = lerp(lerp(dstY[0], dstY[1], u1), lerp(dstY[3], dstY[2], u1), v0);
        float y2 = lerp(lerp(dstY[0], dstY[1], u0), lerp(dstY[3], dstY[2], u0), v1);
        float y3 = lerp(lerp(dstY[0], dstY[1], u1), lerp(dstY[3], dstY[2], u1), v1);
        
        float tx0 = lerp(lerp(srcX[0], srcX[1], u0), lerp(srcX[3], srcX[2], u0), v0);
        float tx1 = lerp(lerp(srcX[0], srcX[1], u1), lerp(srcX[3], srcX[2], u1), v0);
        float tx2 = lerp(lerp(srcX[0], srcX[1], u0), lerp(srcX[3], srcX[2], u0), v1);
        float tx3 = lerp(lerp(srcX[0], srcX[1], u1), lerp(srcX[3], srcX[2], u1), v1);
        
        float ty0 = lerp(lerp(srcY[0], srcY[1], u0), lerp(srcY[3], srcY[2], u0), v0);
        float ty1 = lerp(lerp(srcY[0], srcY[1], u1), lerp(srcY[3], srcY[2], u1), v0);
        float ty2 = lerp(lerp(srcY[0], srcY[1], u0), lerp(srcY[3], srcY[2], u0), v1);
        float ty3 = lerp(lerp(srcY[0], srcY[1], u1), lerp(srcY[3], srcY[2], u1), v1);
        
        float texW = tex.width;
        float texH = tex.height;
        
        vertex(x0, y0, tx0 * texW, ty0 * texH);
        vertex(x1, y1, tx1 * texW, ty1 * texH);
        vertex(x3, y3, tx3 * texW, ty3 * texH);
        vertex(x2, y2, tx2 * texW, ty2 * texH);
      }
    }
    endShape();
  }
  
  void renderHandles() {
    strokeWeight(2);
    for (int i = 0; i < 4; i++) {
      fill(i == selectedCorner ? color(255, 255, 0) : 255);
      stroke(i == selectedCorner ? color(255, 255, 0) : 255);
      ellipse(dstX[i], dstY[i], 24, 24);
      noFill();
      rect(dstX[i]-12, dstY[i]-12, 24, 24);
    }
  }
  
  PImage getTexture() {
    if (isVideo && vid != null) {
      if (vid.available()) {
        vid.read();
      }
      return vid;
    } else if (img != null) {
      return img;
    } else {
      return placeholder;
    }
  }
  
  boolean mousePressed() {
    selectedCorner = -1;
    for (int i = 0; i < 4; i++) {
      if (dist(mouseX, mouseY, dstX[i], dstY[i]) < 20) {
        selectedCorner = i;
        dragOffsetX = mouseX - dstX[i];
        dragOffsetY = mouseY - dstY[i];
        return true;  // Corner selected
      }
    }
    return false;  // No corner selected
  }
  
  void mouseDragged() {
    if (selectedCorner != -1) {
      dstX[selectedCorner] = mouseX - dragOffsetX;
      dstY[selectedCorner] = mouseY - dragOffsetY;
    }
  }
  
  void mouseReleased() {
    selectedCorner = -1;
  }
  
  boolean isPointInQuad(float px, float py) {
    boolean inside = false;
    int n = 4;
    for (int i = 0, j = n - 1; i < n; j = i++) {
      if ((dstY[i] > py) != (dstY[j] > py) &&
          (px < dstX[j] + (dstX[i] - dstX[j]) * (py - dstY[j]) / (dstY[i] - dstY[j] + 0.0001))) {
        inside = !inside;
      }
    }
    return inside;
  }
}

// Grid placeholder helper
PImage createGridTexture(int w, int h, int gridSize) {
  PImage img = createImage(w, h, RGB);
  img.loadPixels();
  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      boolean line = (x % gridSize == 0 || y % gridSize == 0);
      img.pixels[y * w + x] = line ? color(255) : color(70);
    }
  }
  img.updatePixels();
  return img;
}
