'Author: RAUDY CABRERA
Sub Main
	IgnoreWarning(True)
	
	Call importaciones()
	Call unificar()
	Call agregarCampos()
	Call ResumenClientesxLimite()
	Call Ratiosmaximoslimite()
	Call ResumenTransaccionesXMes()
	Call ResumenxTransaccionesTipoCliente()
	Call TransaccionDuplicadas()
	Call TransaccionesSospechosas()
		
	Call exportador()
	
	Client.RefreshFileExplorer
End Sub


Function importaciones
	dbName = "transacciones.IMD"
	Client.ImportDelimFile "C:\Users\infor\Documents\Mis documentos IDEA\Proyectos IDEA\AnalisisGIT\Archivos fuente.ILB\transacciones.csv", dbName, FALSE, "", "C:\Users\infor\Documents\Mis documentos IDEA\Proyectos IDEA\AnalisisGIT\Definiciones de importación.ILB\transacciones.RDF", TRUE
	Client.OpenDatabase (dbName)
	
	dbName = "usuarios.IMD"
	Client.ImportUTF8DelimFile "C:\Users\infor\Documents\Mis documentos IDEA\Proyectos IDEA\AnalisisGIT\Archivos fuente.ILB\usuarios.csv", dbName, FALSE, "", "C:\Users\infor\Documents\Mis documentos IDEA\Proyectos IDEA\AnalisisGIT\Definiciones de importación.ILB\usuarios.RDF", TRUE
	Client.OpenDatabase (dbName)
End Function

Function unificar
	Set db = Client.OpenDatabase("transacciones.IMD")
	Set task = db.JoinDatabase
	task.FileToJoin "usuarios.IMD"
	task.IncludeAllPFields
	task.AddSFieldToInc "NOMBRE"
	task.AddSFieldToInc "PAIS"
	task.AddSFieldToInc "TIPO_CLIENTE"
	task.AddSFieldToInc "LIMITE_CREDITO"
	task.AddMatchKey "ID_USUARIO", "ID_USUARIO", "A"
	dbName = "Transacciones completo.IMD"
		task.PerformTask dbName, "", WI_JOIN_ALL_IN_PRIM
	Set task = Nothing
	Set db = Client.OpenDatabase (dbName)
	
	'Componer campos
	
	Set task = db.TableManagement
	Set field = db.TableDef.NewField
	field.Name = "FECHA"
	field.Description = ""
	field.Type = WI_DATE_FIELD
	field.Equation = "AAAA-MM-DD"
	task.ReplaceField "FECHA", field
	task.PerformTask
	Set task = Nothing
	Set field = Nothing
	
	Set task = db.TableManagement
	Set field = db.TableDef.NewField
	field.Name = "HORA"
	field.Description = ""
	field.Type = WI_TIME_FIELD
	field.Equation = "HH:MM:SS"
	task.ReplaceField "HORA", field
	task.PerformTask
	Set task = Nothing
	Set db = Nothing
	Set field = Nothing
End Function

Function agregarCampos
	Set db = Client.OpenDatabase("Transacciones completo.IMD")
	Set task = db.TableManagement
	Set field = db.TableDef.NewField
	field.Name = "RATIO_USO_CREDITO"
	field.Description = "Campo agregado"
	field.Type = WI_VIRT_NUM
	field.Equation = "Monto / LIMITE_CREDITO"
	field.Decimals = 2
	task.AppendField field
	task.PerformTask
	Set task = Nothing
	Set field = Nothing
	
	Set task = db.TableManagement
	Set field = db.TableDef.NewField
	field.Name = "IVA"
	field.Description = "Campo agregado"
	field.Type = WI_VIRT_NUM
	field.Equation = "MONTO * 0.12"
	field.Decimals = 2
	task.AppendField field
	task.PerformTask
	Set task = Nothing
	Set field = Nothing
	
	Set task = db.TableManagement
	Set field = db.TableDef.NewField
	field.Name = "MES"
	field.Description = "Campo agregado"
	field.Type = WI_VIRT_NUM
	field.Equation = "@Month(FECHA)"
	field.Decimals = 0
	task.AppendField field
	task.PerformTask
	Set task = Nothing
	Set db = Nothing
	Set field = Nothing
End Function


Function ResumenClientesxLimite
	Set db = Client.OpenDatabase("Transacciones completo.IMD")
	Set task = db.Extraction
	task.IncludeAllFields
	dbName = "Monto mayor al 90% de Limite.IMD"
	task.AddExtraction dbName, "", "MONTO > LIMITE_CREDITO * 0.9 "
	task.PerformTask 1, db.Count
	Set task = Nothing
	Set db = Nothing
	Client.OpenDatabase (dbName)
	
	Set db = Client.OpenDatabase("Monto mayor al 90% de Limite.IMD")
	Set task = db.Summarization
	task.AddFieldToSummarize "NOMBRE"
	task.AddFieldToTotal "MONTO"
	task.AddFieldToTotal "LIMITE_CREDITO"
	dbName = "Resumen Clientes x Limite.IMD"
	task.OutputDBName = dbName
	task.CreatePercentField = FALSE
	task.StatisticsToInclude = SM_MAX
	task.PerformTask
	Set task = Nothing
	Set db = Nothing
	Client.OpenDatabase (dbName)
End Function

Function Ratiosmaximoslimite
	Set db = Client.OpenDatabase("Transacciones completo.IMD")
	Set task = db.TopRecordsExtraction
	task.IncludeAllFields
	task.AddKey "RATIO_USO_CREDITO", "D"
	dbName = "Ratios maximos limite.IMD"
	task.OutputFileName = dbName
	task.NumberOfRecordsToExtract = 10
	task.PerformTask
	Set task = Nothing
	Set db = Nothing
	Client.OpenDatabase (dbName)
End Function

Function ResumenTransaccionesXMes
	Set db = Client.OpenDatabase("Transacciones completo.IMD")
	Set task = db.Summarization
	task.AddFieldToSummarize "MES"
	task.AddFieldToTotal "MONTO"
	dbName = "Resumen transacciones x mes.IMD"
	task.OutputDBName = dbName
	task.CreatePercentField = FALSE
	task.StatisticsToInclude = SM_SUM
	task.PerformTask
	Set task = Nothing
	Set db = Nothing
	Client.OpenDatabase (dbName)
End Function

Function ResumenxTransaccionesTipoCliente
	Set db = Client.OpenDatabase("Transacciones completo.IMD")
	Set task = db.Summarization
	task.AddFieldToSummarize "TIPO_CLIENTE"
	task.AddFieldToTotal "MONTO"
	dbName = "Resumen x transacciones por tipo de cliente.IMD"
	task.OutputDBName = dbName
	task.CreatePercentField = FALSE
	task.StatisticsToInclude = SM_SUM
	task.PerformTask
	Set task = Nothing
	Set db = Nothing
	Client.OpenDatabase (dbName)
End Function

Function TransaccionDuplicadas
	Set db = Client.OpenDatabase("Transacciones completo.IMD")
	Set task = db.DupKeyDetection
	task.IncludeAllFields
	task.AddKey "ID_TRANSACCION", "A"
	task.OutputDuplicates = TRUE
	dbName = "Transaccion Duplicadas.IMD"
	task.PerformTask dbName, ""
	Set task = Nothing
	Set db = Nothing
	Client.OpenDatabase (dbName)
End Function

Function TransaccionesSospechosas
	Set db = Client.OpenDatabase("Transacciones completo.IMD")
	Set task = db.Extraction
	task.IncludeAllFields
	dbName = "Transacciones Sospechosas.IMD"
	task.AddExtraction dbName, "", "HORA >= ""00:00:00"" .AND. HORA <= ""05:00:00"""
	task.PerformTask 1, db.Count
	Set task = Nothing

	Set db = Client.OpenDatabase("Transacciones Sospechosas.IMD")
	Set task = db.Summarization
	task.AddFieldToSummarize "NOMBRE"
	task.AddFieldToTotal "MONTO"
	dbName = "Resumen Clientes con transacciones sospechosas.IMD"
	task.OutputDBName = dbName
	task.CreatePercentField = FALSE
	task.StatisticsToInclude = SM_AVERAGE
	task.PerformTask
	Set task = Nothing
	Set db = Nothing
	Client.OpenDatabase (dbName)
End Function

Function exportarACSV(filename As String)
	Set db = Client.OpenDatabase(filename)
	Set task = db.ExportDatabase
	task.IncludeFieldNames = TRUE
	task.IncludeAllFields
	eqn = ""
	task.Separators ";", "."
	ruta = "C:\Users\infor\Documents\Mis documentos IDEA\Proyectos IDEA\AnalisisGIT\Exportaciones.ILB\" & filename & ".CSV"
	task.PerformTask ruta, "Database", "CSV", 1, db.Count, eqn
	Set db = Nothing
	Set task = Nothing
End Function

Function exportador
	Call exportarACSV("Resumen Clientes x Limite")
	Call exportarACSV("Ratios maximos limite")
	Call exportarACSV("Resumen transacciones x mes")
	Call exportarACSV("Resumen x transacciones por tipo de cliente")
	Call exportarACSV("Transaccion Duplicadas")
	Call exportarACSV("Resumen Clientes con transacciones sospechosas")
End Function

