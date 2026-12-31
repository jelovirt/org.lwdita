package com.elovirta.dita.markdown;

import static org.junit.jupiter.api.Assertions.assertEquals;

import com.elovirta.dita.utils.ClasspathURIResolver;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Paths;
import javax.xml.transform.Transformer;
import javax.xml.transform.TransformerFactory;
import javax.xml.transform.stream.StreamResult;
import javax.xml.transform.stream.StreamSource;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

public class AstToMdxTest {

  @ParameterizedTest
  @ValueSource(strings = { "component", "component-table", "escape", "yaml" })
  public void testAst(String name) throws Exception {
    final byte[] act = run("output/ast/mdx/" + name + ".xml");
    final byte[] exp = read("output/mdx/" + name + ".mdx");
    assertEquals(new String(exp, StandardCharsets.UTF_8).trim(), new String(act, StandardCharsets.UTF_8).trim());
  }

  private byte[] run(final String input) throws Exception {
    final ByteArrayOutputStream o = new ByteArrayOutputStream();
    try (
      InputStream style = getClass().getResourceAsStream("/ast-mdx.xsl");
      InputStream ri = getClass().getResourceAsStream("/" + input)
    ) {
      final TransformerFactory tf = TransformerFactory.newInstance();
      tf.setURIResolver(new ClasspathURIResolver(tf.getURIResolver()));
      final Transformer t = tf.newTransformer(new StreamSource(style, "classpath:///ast-mdx.xsl"));
      t.transform(new StreamSource(ri), new StreamResult(o));
    }
    return o.toByteArray();
  }

  private byte[] read(final String input) throws Exception {
    return Files.readAllBytes(Paths.get(getClass().getResource("/" + input).toURI()));
  }
}
