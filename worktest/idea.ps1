# A project with a data source in .idea, as another program writes it.
$d = 'C:\worktest\idea-demo'; New-Item -ItemType Directory -Force "$d\.idea" | Out-Null
Copy-Item C:\worktest\db-demo\kunden.sqlite "$d\kunden.sqlite"
[IO.File]::WriteAllText("$d\.idea\dataSources.xml", @'
<?xml version="1.0" encoding="UTF-8"?>
<project version="4">
  <component name="DataSourceManagerImpl" format="xml" multifile-model="true">
    <data-source source="LOCAL" name="Kunden" uuid="11111111-2222-3333-4444-555555555555">
      <driver-ref>sqlite.xerial</driver-ref>
      <synchronize>true</synchronize>
      <jdbc-driver>org.sqlite.JDBC</jdbc-driver>
      <jdbc-url>jdbc:sqlite:$PROJECT_DIR$/kunden.sqlite</jdbc-url>
      <working-dir>$ProjectFileDir$</working-dir>
    </data-source>
  </component>
</project>
'@, (New-Object Text.UTF8Encoding $false))
Get-ChildItem -Recurse -File $d | ForEach-Object FullName
