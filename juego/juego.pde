import android.media.MediaPlayer;
import android.content.res.AssetFileDescriptor;
import android.app.AlertDialog;
import android.widget.EditText;
import android.content.DialogInterface;
import android.text.InputType;
import java.net.*;
import java.io.*;
import java.util.*;


PImage fondoInicio;
PImage naveJugador, naveEnemigo, rayoImg;

MediaPlayer sonidoDisparo;
MediaPlayer musicaFondo;


int naveW = 240;
int naveH = 240;
float naveJugadorX, naveJugadorY;
float naveEnemigoX, naveEnemigoY;
float velEnemigo = 4.0;

int vidaJugador = 30;
int vidaEnemigo = 30;

int cooldownJugador = 500;
int cooldownEnemigo = 1000;
int ultimoDisparoJugador = 0;
int ultimoDisparoEnemigo = 0;

boolean juegoIniciado = false;
boolean juegoTerminado = false;
boolean sonidoActivado = true; 
String mensajeFinal = "";

int fase = 1;  

int btnAncho = 400;
int btnAlto = 100;
PVector btnJugar, btnSalir, btnSonido, btnMulti;

boolean modoMultijugador = false;
boolean elegirRol = false;
boolean soyHost = false;
PVector btnHost, btnCliente;
String ipHostIngresada = "";
String ipLocalHost = "";
boolean mostrandoIP = false;


ServerThread servidor;
ClientThread cliente;

final String IP_HOST_POR_DEFECTO = "192.168.0.14";

float naveRemotaX = -1000; 
boolean remotoDisparo = false;

int enviarInterval = 100; 
int ultimoEnvio = 0;

class Rayo {
  float x, y;
  float velY;
  float velX;
  boolean desdeEnemigo; 
  
  Rayo(float x, float y, boolean desdeEnemigo, float velX) {
    this.x = x;
    this.y = y;
    this.desdeEnemigo = desdeEnemigo;
    this.velY = (desdeEnemigo) ? 10 : -10;
    this.velX = velX;
  }
  
  void mover() {
    y += velY;
    x += velX;
  }
  
  void mostrar() {
    image(rayoImg, x, y, 40, 80);
  }
  
  boolean fueraPantalla() {
    return (y > height || y < 0);
  }
}

ArrayList<Rayo> rayos = new ArrayList<Rayo>();


void setup() {
  fullScreen();
  imageMode(CENTER);
  textAlign(CENTER, CENTER);
  textSize(60);
  fill(255);

  fondoInicio = loadImage("fondo_inicio.png");
  naveJugador = loadImage("nave_abajo.png");
  naveEnemigo = loadImage("nave_arriba.png");
  rayoImg = loadImage("rayo.png");

  naveJugadorX = width / 2 - naveW / 2;
  naveJugadorY = height - naveH - 50;

  naveEnemigoX = width / 2 - naveW / 2;
  naveEnemigoY = 50;

  btnJugar = new PVector(width/2 - btnAncho/2, height/2 - 150);
  btnSalir = new PVector(width/2 - btnAncho/2, height/2);
  btnSonido = new PVector(width/2 - btnAncho/2, height/2 + 150);
  btnMulti = new PVector(width/2 - btnAncho/2, height/2 - 300);

  btnHost = new PVector(width/2 - btnAncho/2, height/2 - 150);
  btnCliente = new PVector(width/2 - btnAncho/2, height/2 + 50);

  cargarSonidos();
  if (sonidoActivado && musicaFondo != null) musicaFondo.start();
}


void draw() {
  if (!juegoIniciado) {
    image(fondoInicio, width/2, height/2, width, height);

    fill(0, 150, 255);
    rect(btnMulti.x, btnMulti.y, btnAncho, btnAlto, 20);
    rect(btnJugar.x, btnJugar.y, btnAncho, btnAlto, 20);
    rect(btnSalir.x, btnSalir.y, btnAncho, btnAlto, 20);
    rect(btnSonido.x, btnSonido.y, btnAncho, btnAlto, 20);

    fill(255);
    textSize(40);
    text("MULTIJUGADOR", btnMulti.x + btnAncho/2, btnMulti.y + btnAlto/2);
    text("JUGAR", btnJugar.x + btnAncho/2, btnJugar.y + btnAlto/2);
    text("SALIR", btnSalir.x + btnAncho/2, btnSalir.y + btnAlto/2);
    text("SONIDO: " + (sonidoActivado ? "SONIDO" : "SILENCIO"), btnSonido.x + btnAncho/2, btnSonido.y + btnAlto/2);


    if (elegirRol) {
      fill(0, 150, 255, 220);
      rect(width/2 - 420, height/2 - 240, 840, 400, 30);
      fill(255);
      textSize(36);
      text("Elige rol", width/2, height/2 - 160);

      fill(0, 150, 255);
      rect(btnHost.x, btnHost.y, btnAncho, btnAlto, 20);
      rect(btnCliente.x, btnCliente.y, btnAncho, btnAlto, 20);
      fill(255);
      textSize(40);
      text("HOST (crear partida)", btnHost.x + btnAncho/2, btnHost.y + btnAlto/2);
      text("CLIENTE (conectarse)", btnCliente.x + btnAncho/2, btnCliente.y + btnAlto/2);
    }


    if (mostrandoIP) {
      fill(0, 0, 0, 180);
      rect(width/2 - 500, height - 220, 1000, 160, 20);
      fill(255);
      textSize(28);
      text("IP del HOST: " + ipLocalHost, width/2, height - 170);
      textSize(20);
      text("El cliente debe usar esta IP para conectarse (ej. 192.168.0.14).", width/2, height - 130);
    }

    return;
  }


  if (juegoTerminado) {
    image(fondoInicio, width/2, height/2, width, height);
    fill(255);
    textSize(80);
    text(mensajeFinal, width/2, height/2);
    textSize(40);
    text("Toca para reiniciar", width/2, height - 150);
    return;
  }


  image(fondoInicio, width/2, height/2, width, height);


  if (!modoMultijugador) {
    naveEnemigoX += velEnemigo;
    if (naveEnemigoX > width - naveW || naveEnemigoX < 0) {
      velEnemigo *= -1;
    }
    image(naveEnemigo, naveEnemigoX + naveW/2, naveEnemigoY + naveH/2, naveW, naveH);
  } else {

    image(naveEnemigo, naveRemotaX + naveW/2, naveEnemigoY + naveH/2, naveW, naveH);
  }

  fill(255, 0, 0);
  rect(50, 40, map(vidaEnemigo, 0, 30, 0, width - 100), 20);

  if (mousePressed) {
    naveJugadorX = constrain(mouseX - naveW/2, 0, width - naveW);
  }
  image(naveJugador, naveJugadorX + naveW/2, naveJugadorY + naveH/2, naveW, naveH);

  fill(0, 0, 255);
  rect(50, height - 60, map(vidaJugador, 0, 30, 0, width - 100), 20);

  int ahora = millis();
  if (!modoMultijugador) {
    if (ahora - ultimoDisparoEnemigo >= cooldownEnemigo) {
      dispararEnemigo();
      ultimoDisparoEnemigo = ahora;
    }
  }


  for (int i = rayos.size()-1; i >= 0; i--) {
    Rayo r = rayos.get(i);
    r.mover();
    r.mostrar();

    if (r.desdeEnemigo) {
      if (r.x > naveJugadorX && r.x < naveJugadorX + naveW &&
          r.y > naveJugadorY && r.y < naveJugadorY + naveH) {
        vidaJugador -= 5;
        rayos.remove(i);
        continue;
      }
    } else {

      float objetivoX = (!modoMultijugador) ? naveEnemigoX : naveRemotaX;
      if (r.x > objetivoX && r.x < objetivoX + naveW &&
          r.y > naveEnemigoY && r.y < naveEnemigoY + naveH) {
        vidaEnemigo -= 5;
        rayos.remove(i);
        continue;
      }
    }
    
    if (r.fueraPantalla()) rayos.remove(i);
  }


  if (vidaJugador <= 0) {
 
    mensajeFinal = "HAS PERDIDO";

    if (modoMultijugador) {
      enviarAotro("GANASTE");
    }

    juegoTerminado = true;
    if (musicaFondo != null) musicaFondo.pause();
    cerrarConexiones();
  } else if (vidaEnemigo <= 0) {
    if (fase < 3) {
      fase++;
      vidaEnemigo = 30;
      cooldownEnemigo = max(200, cooldownEnemigo - 200); 
      println("Nueva fase: " + fase);
    } else {

      mensajeFinal = "HAS GANADO";


      if (modoMultijugador) {
        enviarAotro("PERDISTE");
      }

      juegoTerminado = true;
      if (musicaFondo != null) musicaFondo.pause();
      cerrarConexiones();
    }
  }


  if (modoMultijugador && millis() - ultimoEnvio >= enviarInterval) {
    String msg = "POS:" + nf(naveJugadorX, 1, 2); 
    enviarAotro(msg);
    ultimoEnvio = millis();
  }
}


void mousePressed() {

  if (!juegoIniciado) {

    if (mouseX > btnMulti.x && mouseX < btnMulti.x + btnAncho &&
        mouseY > btnMulti.y && mouseY < btnMulti.y + btnAlto) {
      elegirRol = true;
      return;
    }

    if (elegirRol) {

      if (mouseX > btnHost.x && mouseX < btnHost.x + btnAncho &&
          mouseY > btnHost.y && mouseY < btnHost.y + btnAlto) {
        soyHost = true;
        modoMultijugador = true;
        elegirRol = false;
        juegoIniciado = true;
        juegoTerminado = false;
        fase = 1;
        vidaJugador = 30;
        vidaEnemigo = 30;
        rayos.clear();
        cooldownEnemigo = 1000;


        servidor = new ServerThread();
        servidor.start();


        ipLocalHost = getLocalIpAddress();
        mostrandoIP = true;

        if (sonidoActivado && musicaFondo != null) musicaFondo.start();
        return;
      }


      if (mouseX > btnCliente.x && mouseX < btnCliente.x + btnAncho &&
          mouseY > btnCliente.y && mouseY < btnCliente.y + btnAlto) {
        soyHost = false;
        modoMultijugador = true;
        elegirRol = false;

        pedirIPConPrefill(IP_HOST_POR_DEFECTO);
        return;
      }
    }

    if (mouseX > btnJugar.x && mouseX < btnJugar.x + btnAncho &&
        mouseY > btnJugar.y && mouseY < btnJugar.y + btnAlto) {
      juegoIniciado = true;
      juegoTerminado = false;
      fase = 1;
      vidaJugador = 30;
      vidaEnemigo = 30;
      rayos.clear();
      cooldownEnemigo = 1000;
      modoMultijugador = false;

      if (sonidoActivado && musicaFondo != null) musicaFondo.start();
      return;
    }

    if (mouseX > btnSalir.x && mouseX < btnSalir.x + btnAncho &&
        mouseY > btnSalir.y && mouseY < btnSalir.y + btnAlto) {
      exit();
      return;
    }

    if (mouseX > btnSonido.x && mouseX < btnSonido.x + btnAncho &&
        mouseY > btnSonido.y && mouseY < btnSonido.y + btnAlto) {
      sonidoActivado = !sonidoActivado;
      if (!sonidoActivado && musicaFondo != null) musicaFondo.pause();
      else if (sonidoActivado && musicaFondo != null) musicaFondo.start();
      return;
    }

    return;
  }

  if (juegoTerminado) {
    juegoTerminado = false;
    juegoIniciado = false;
    modoMultijugador = false;
    mostrandoIP = false;
    cerrarConexiones();
    return;
  }

  int ahora = millis();
  if (ahora - ultimoDisparoJugador >= cooldownJugador) {
    rayos.add(new Rayo(naveJugadorX + naveW/2, naveJugadorY, false, 0));
    ultimoDisparoJugador = ahora;
    reproducirSonidoDisparo();


    if (modoMultijugador) {
      enviarAotro("SHOT");
    }
  }
}

void dispararEnemigo() {
  float centro = naveEnemigoX + naveW/2;
  if (fase == 1) {
    rayos.add(new Rayo(centro, naveEnemigoY + naveH, true, 0));
  } else if (fase == 2) {
    rayos.add(new Rayo(centro - 40, naveEnemigoY + naveH, true, 0));
    rayos.add(new Rayo(centro + 40, naveEnemigoY + naveH, true, 0));
  } else if (fase == 3) {
    rayos.add(new Rayo(centro, naveEnemigoY + naveH, true, 0));
    rayos.add(new Rayo(centro - 40, naveEnemigoY + naveH, true, -2));
    rayos.add(new Rayo(centro + 40, naveEnemigoY + naveH, true, 2));
  }
  reproducirSonidoDisparo();
}

void cargarSonidos() {
  try {
    AssetFileDescriptor afd1 = getActivity().getAssets().openFd("laser.mp3");
    sonidoDisparo = new MediaPlayer();
    sonidoDisparo.setDataSource(afd1.getFileDescriptor(), afd1.getStartOffset(), afd1.getLength());
    sonidoDisparo.prepare();

    AssetFileDescriptor afd2 = getActivity().getAssets().openFd("musica_fondo.mp3");
    musicaFondo = new MediaPlayer();
    musicaFondo.setDataSource(afd2.getFileDescriptor(), afd2.getStartOffset(), afd2.getLength());
    musicaFondo.setLooping(true);
    musicaFondo.prepare();
  } catch (Exception e) {
    println("Error cargando sonidos: " + e.getMessage());
  }
}

void reproducirSonidoDisparo() {
  try {
    if (sonidoActivado && sonidoDisparo != null) {
      sonidoDisparo.seekTo(0);
      sonidoDisparo.start();
    }
  } catch (Exception e) {
    println("Error al reproducir disparo: " + e.getMessage());
  }
}

void pedirIPConPrefill(final String prefill) {
  getActivity().runOnUiThread(new Runnable(){
    public void run(){
      final EditText input = new EditText(getActivity());
      input.setInputType(InputType.TYPE_CLASS_TEXT);
      input.setHint(prefill);
      input.setText(prefill);

      AlertDialog.Builder builder = new AlertDialog.Builder(getActivity());
      builder.setTitle("IP del HOST");
      builder.setMessage("Introduce la IP del host (ej. 192.168.0.14):");
      builder.setView(input);

      builder.setPositiveButton("Conectar", new DialogInterface.OnClickListener() {
        public void onClick(DialogInterface dialog, int which) {
          ipHostIngresada = input.getText().toString().trim();
          if (ipHostIngresada.length() > 0) {

            cliente = new ClientThread(ipHostIngresada);
            cliente.start();

            juegoIniciado = true;
            juegoTerminado = false;
            fase = 1;
            vidaJugador = 30;
            vidaEnemigo = 30;
            rayos.clear();
            cooldownEnemigo = 1000;
            if (sonidoActivado && musicaFondo != null) musicaFondo.start();
          } else {
            modoMultijugador = false;
            elegirRol = false;
          }
        }
      });

      builder.setNegativeButton("Cancelar", new DialogInterface.OnClickListener() {
        public void onClick(DialogInterface dialog, int which) {
          modoMultijugador = false;
          elegirRol = false;
          dialog.cancel();
        }
      });

      builder.show();
    }
  });
}


void enviarAotro(String msg) {
  if (soyHost && servidor != null) {
    servidor.enviar(msg);
  } else if (!soyHost && cliente != null) {
    cliente.enviar(msg);
  }
}


synchronized void procesarMensaje(String data) {
  if (data == null) return;
  if (data.startsWith("POS:")) {
    try {
      String s = data.substring(4);
      float x = Float.parseFloat(s);
      naveRemotaX = x;
    } catch(Exception e) {
      println("Error parse POS: " + e);
    }
  } else if (data.equals("SHOT")) {

    rayos.add(new Rayo(naveRemotaX + naveW/2, naveEnemigoY + naveH, true, 0));
  } else if (data.startsWith("MSG:")) {
    String s = data.substring(4);
    println("MSG recibido: " + s);

  } else if (data.equals("YOU_LOSE")) {
    mensajeFinal = "HAS PERDIDO";
    juegoTerminado = true;
    if (musicaFondo != null) musicaFondo.pause();

  } else if (data.equals("YOU_WIN")) {
    mensajeFinal = "HAS GANADO";
    juegoTerminado = true;
    if (musicaFondo != null) musicaFondo.pause();
  }
}


void cerrarConexiones() {
  if (servidor != null) servidor.cerrar();
  if (cliente != null) cliente.cerrar();
  servidor = null;
  cliente = null;
  mostrandoIP = false;
}


String getLocalIpAddress() {
  try {
    for (Enumeration<NetworkInterface> en = NetworkInterface.getNetworkInterfaces(); en.hasMoreElements();) {
      NetworkInterface intf = en.nextElement();
      for (Enumeration<InetAddress> enumIpAddr = intf.getInetAddresses(); enumIpAddr.hasMoreElements();) {
        InetAddress inetAddress = enumIpAddr.nextElement();
        if (!inetAddress.isLoopbackAddress() && inetAddress instanceof Inet4Address) {
          return inetAddress.getHostAddress();
        }
      }
    }
  } catch (SocketException ex) {
    println("Error obteniendo IP local: " + ex);
  }
  return "127.0.0.1";
}



class ServerThread extends Thread {
  ServerSocket server = null;
  Socket socket = null;
  PrintWriter out = null;
  BufferedReader in = null;
  boolean running = true;

  public void run() {
    try {
      server = new ServerSocket(5000);
      server.setReuseAddress(true);
      println("Servidor iniciado en puerto 5000, esperando cliente...");
      socket = server.accept();
      println("Cliente conectado: " + socket.getInetAddress());

      out = new PrintWriter(new BufferedWriter(new OutputStreamWriter(socket.getOutputStream())), true);
      in  = new BufferedReader(new InputStreamReader(socket.getInputStream()));

      String line;
      while (running && (line = in.readLine()) != null) {
        println("Recibido del cliente: " + line);
        procesarMensaje(line);
      }
    } catch (Exception e) {
      println("Error servidor: " + e);
    } finally {
      cerrar();
    }
  }

  void enviar(String msg) {
    try {
      if (out != null) {
        out.println(msg);
      }
    } catch (Exception e) {
      println("Error enviar servidor: " + e);
    }
  }

  void cerrar() {
    running = false;
    try { if (in != null) in.close(); } catch(Exception e) {}
    try { if (out != null) out.close(); } catch(Exception e) {}
    try { if (socket != null) socket.close(); } catch(Exception e) {}
    try { if (server != null) server.close(); } catch(Exception e) {}
    println("Servidor cerrado.");
  }
}

class ClientThread extends Thread {
  String ip;
  Socket socket = null;
  PrintWriter out = null;
  BufferedReader in = null;
  boolean running = true;

  ClientThread(String ip) {
    this.ip = ip;
  }

  public void run() {
    try {
      println("Intentando conectar a " + ip + ":5000 ...");
      socket = new Socket();
      socket.connect(new InetSocketAddress(ip, 5000), 5000); 
      println("Conectado a host!");

      out = new PrintWriter(new BufferedWriter(new OutputStreamWriter(socket.getOutputStream())), true);
      in  = new BufferedReader(new InputStreamReader(socket.getInputStream()));

      String line;
      while (running && (line = in.readLine()) != null) {
        println("Recibido del host: " + line);
        procesarMensaje(line);
      }
    } catch (Exception e) {
      println("Error cliente: " + e);
     
      modoMultijugador = false;
      juegoIniciado = false;
    } finally {
      cerrar();
    }
  }

  void enviar(String msg) {
    try {
      if (out != null) {
        out.println(msg);
      }
    } catch (Exception e) {
      println("Error enviar cliente: " + e);
    }
  }

  void cerrar() {
    running = false;
    try { if (in != null) in.close(); } catch(Exception e) {}
    try { if (out != null) out.close(); } catch(Exception e) {}
    try { if (socket != null) socket.close(); } catch(Exception e) {}
    println("Cliente cerrado.");
  }
}
