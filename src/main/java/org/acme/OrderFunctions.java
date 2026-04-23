package org.acme;

import jakarta.enterprise.context.ApplicationScoped;
import java.util.HashMap;
import java.util.Map;

@ApplicationScoped
public class OrderFunctions {

    public Map<String, Object> passThrough(Object orderId, Object customerId, Object amount) {
        Map<String, Object> out = new HashMap<>();
        out.put("orderId", orderId);
        out.put("customerId", customerId);
        out.put("amount", amount);
        return out;
    }
}
