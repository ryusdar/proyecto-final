package com.Backend_vynta.config;

import com.Backend_vynta.model.Categoria;
import com.Backend_vynta.model.EstadoProducto;
import com.Backend_vynta.model.Producto;
import com.Backend_vynta.model.Usuario;
import com.Backend_vynta.model.Vendedor;
import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;
import jakarta.transaction.Transactional;
import org.springframework.boot.CommandLineRunner;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.util.List;

@Component
public class DataSeeder implements CommandLineRunner {

    @PersistenceContext
    private EntityManager em;

    @Override
    @Transactional
    public void run(String... args) {
        Long totalProductos = em.createQuery("SELECT COUNT(p) FROM Producto p", Long.class).getSingleResult();
        if (totalProductos != null && totalProductos >= 6) {
            return;
        }

        List<Vendedor> vendedores = em.createQuery("SELECT v FROM Vendedor v", Vendedor.class)
                .setMaxResults(1)
                .getResultList();

        Vendedor vendedor;
        if (!vendedores.isEmpty()) {
            vendedor = vendedores.get(0);
        } else {
            Usuario usuario = new Usuario();
            usuario.setNombre("Tienda Oficial Vynta");
            usuario.setEmail("tienda@vynta.com");
            usuario.setPasswordHash("$2a$10$7EqJtq98hPqEX7fNZaFWoOhi5.9h0f7E1p8y2u3i4o5p6a7s8d9f0");
            em.persist(usuario);
            em.flush();

            vendedor = new Vendedor();
            vendedor.setUsuario(usuario);
            vendedor.setNombreTienda("Tienda Oficial Vynta");
            vendedor.setDescripcion("Productos artesanales y destacados");
            vendedor.setActivo(true);
            em.persist(vendedor);
        }

        Categoria catManualidades = obtenerOCrearCategoria("Manualidades");
        Categoria catCeramica = obtenerOCrearCategoria("Cerámica");
        Categoria catTextil = obtenerOCrearCategoria("Textil");
        Categoria catAccesorios = obtenerOCrearCategoria("Accesorios");

        // Si quieres más productos, solo copia y pega una de estas líneas cambiando los datos:
        crearProducto(vendedor, catManualidades, "Cuaderno Artesanal", "Cuaderno cosido a mano con tapas recicladas", "4500.00", 10, "https://picsum.photos/seed/cuaderno/400");
        crearProducto(vendedor, catManualidades, "Vela Aromática de Soja", "Vela artesanal con esencia de vainilla", "4900.00", 12, "https://picsum.photos/seed/vela/400");
        crearProducto(vendedor, catCeramica, "Taza de Cerámica", "Taza esmaltada a mano de 350 ml", "6200.00", 8, "https://picsum.photos/seed/taza/400");
        crearProducto(vendedor, catCeramica, "Maceta Nórdica", "Maceta de barro pintada a mano", "5400.00", 15, "https://picsum.photos/seed/maceta/400");
        crearProducto(vendedor, catTextil, "Bolso de Tela Bordado", "Tote bag de lienzo con bordado floral", "8500.00", 6, "https://picsum.photos/seed/bolso/400");
        crearProducto(vendedor, catAccesorios, "Pulsera Tejida", "Pulsera ajustable con cuentas de madera", "2800.00", 20, "https://picsum.photos/seed/pulsera/400");
    }

    private Categoria obtenerOCrearCategoria(String nombre) {
        List<Categoria> existentes = em.createQuery(
                        "SELECT c FROM Categoria c WHERE c.nombre = :nombre", Categoria.class)
                .setParameter("nombre", nombre)
                .setMaxResults(1)
                .getResultList();
        if (!existentes.isEmpty()) {
            return existentes.get(0);
        }
        Categoria categoria = new Categoria();
        categoria.setNombre(nombre);
        em.persist(categoria);
        return categoria;
    }

    private void crearProducto(Vendedor vendedor, Categoria categoria, String nombre,
                               String descripcion, String precio, int stock, String imagenUrl) {
        Producto producto = new Producto();
        producto.setVendedor(vendedor);
        producto.setCategoria(categoria);
        producto.setNombre(nombre);
        producto.setDescripcion(descripcion);
        producto.setPrecio(new BigDecimal(precio));
        producto.setStock(stock);
        producto.setImagenUrl(imagenUrl);
        producto.setEstado(EstadoProducto.activo);
        em.persist(producto);
    }
}