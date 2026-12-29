#Include "Protheus.Ch"
#Include "TOTVS.Ch"

/*
=====================================================================================
Programa.:              MT120BRW
Autor....:              FSW - DWC Consult	
Data.....:              21/03/2019 
Descricao / Objetivo:   Adiciona botões no Browse do Pedido de Compras e 
						Autorização de Entrega.
Doc. Origem:            
Solicitante:            Compras
Uso......:              Caoa Montadora de Veiculos
Obs......:
=====================================================================================
Histórico de Alterações:

** 18/07/2019 - CAOA - Evandro A Mariano dos Santos 
Adicionado Botão "Audit.Doc.CAOA", {|| U_ZCOMF001("CP")} 
Adicionado Botão "Impr.PC.CAOA", "U_ZCOMR001()"
=====================================================================================
*/

User Function MT120BRW()
Local nOpcX	:= 2
Local nI    := 0 //Patini:Variável de controle de loop
Local cPesqSub := "CONHECIMENTO" //Patini:Nome do submenu a ser excluído
Local nPosSub  := 0

//Patini:Excluir submenu "Conhecimento" sem depender de posição fixa e sem erro de tipo no Upper()
	nPosSub := aScan(aRotina, {|x| ValType(x[01]) == "C" .And. Upper(StrTran(x[01], "&", "")) == cPesqSub})
	If nPosSub > 0
		aDel(aRotina, nPosSub)
		aSize(aRotina, Len(aRotina)-1)
	EndIf

	// (sanitização do aRotina será feita no final, antes do Return)
//------------------------------------------------------------------------------------------------------------------------
	If FindFunction("U_HISTSC7")
		aAdd(aRotina, {'Hist. Alterações' ,"U_HISTSC7" , 0 , 2, 0, Nil})
	EndIf

	//18/07/2019 - CAOA - Evandro A Mariano dos Santos - Adicionado Botão
	If FindFunction("U_ZCOMF001")
		If AllTrim(FunName()) == "MATA121"
			Aadd( aRotina, { "Audit.Doc.CAOA", "U_ZCOMF001('PC')", 0, 0 } )
		ElseIf AllTrim(FunName()) == "MATA122"
			Aadd( aRotina, { "Audit.Doc.CAOA", "U_ZCOMF001('AE')", 0, 0 } )
		EndIf
	EndIf
	//Chamado 258 
	If FindFunction("U_ZCOMF015")
		Aadd( aRotina, { "Trilha Segurança", "U_ZCOMF015('PC'," + cValToChar(nOpcX) + ",.T.)", 0, 0 } )
	EndIf
	//Chamado 767
	If FindFunction("U_ZGENAUDIT")
		AAdd( aRotina, { "*Audit Trail"    , "U_ZGENAUDIT('SC7', SC7->(RECNO()))"            , 0, 0 } )
	EndIf
	//18/07/2019 - CAOA - Evandro A Mariano dos Santos - Adicionado Botão
	If FindFunction("U_ZCOMR001")
		Aadd( aRotina, { "Emissao PC. CAOA", "U_ZCOMR001()", 0, 0 } )
	EndIf
		
	//24/07/2025 - CAOA - Gilvan Reis
	If FindFunction("U_F0119907")
		Aadd( aRotina, { "Antecipação de Pgto.", "U_F0119907()", 0, 0 } )
	EndIf

	//Id 200 - Gap 035
	If FindFunction("U_F0103502")
		U_F0103502(aRotina)
	EndIf

	If FindFunction("U_F0103506")
		AAdd(aRotina, {"Notificaçao de Cancelamento", "U_F0103506(, .T.)", 0, 0 } )
	EndIf
  	//Patini:Adicionar submenu "Banco de Conhecimento"
	If FindFunction("U_ZCOMF059")
		// Evita erro no CANUSEGED (FWMBrowse) quando o padrão tenta aplicar Upper() no 2o parâmetro
		AAdd(aRotina, {"Banco de Conhecimento", "U_ZCOMF059()", 0, 0 } )
	EndIf

	//Id 448
	If FindFunction("U_F0144801")
		AAdd(aRotina, {"Finalizar Elaboração PC", "U_F0144801()", 0, 0 })
	EndIf

	// Sanitização FINAL do menu (precisa ser no final, depois de todos os AAdd/U_F0103502 etc.)
	// CANUSEGED do FWMBrowse aplica Upper() e espera Character.
	//Patini:Sanitização FINAL do menu (precisa ser no final, depois de todos os AAdd/U_F0103502 etc.)
	For nI := Len(aRotina) To 1 Step -1
		If ValType(aRotina[nI, 1]) <> "C" .Or. ValType(aRotina[nI, 2]) <> "C"
			aDel(aRotina, nI)
			aSize(aRotina, Len(aRotina)-1)
		EndIf
	Next
		
Return( aRotina )
