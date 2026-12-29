#INCLUDE "Totvs.ch"




USER FUNCTION EICLC100()
	Local cParam := ""

	If ValType(ParamIXB) == "C"
		cParam:= ParamIXB
	EndIf

	If cParam == "INCLUI_BOTAO"
	ElseIf cParam == "ALTERA_BOTAO"
		AAdd(aBotao, { "PESQUISA",              {|| U_HubMn1()}, "Cartas de Crédito", "incluir PO" })
        /*
        AAdd(aBotao, { "PESQUISA",              {|| U_CAOA2POA()}, "Cartas de Crédito", "Alterar PO" })
        AAdd(aBotao, { "PESQUISA",              {|| U_CAOA2POE()}, "Cartas de Crédito", "Excluir PO" })
        AAdd(aBotao, { "PESQUISA",              {|| U_CAOA2POV()}, "Cartas de Crédito", "Visualizar PO" })
        */

		AAdd(aBotao, { "PESQUISA",              {|| U_HubMn2() }, "Cartas de Crédito", "Incluir Despesas" })
        /*
        AAdd(aBotao, { "PESQUISA",              {|| U_CAOADESA() }, "Cartas de Crédito", "Alterar Despesas" })
        AAdd(aBotao, { "PESQUISA",              {|| U_CAOADESE() }, "Cartas de Crédito", "Excluir Despesas" })
        AAdd(aBotao, { "PESQUISA",              {|| U_CAOADESV() }, "Cartas de Crédito", "Visualizar Despesas" })
        */


		AAdd(aBotao, { "PESQUISA",              {|| U_HubMn3() }, "Cartas de Crédito", "Incluir Processos" })
         /*
        AAdd(aBotao, { "PESQUISA",              {|| U_CAOAPROA() }, "Cartas de Crédito", "Alterar Processos" })
        AAdd(aBotao, { "PESQUISA",              {|| U_CAOAPROE() }, "Cartas de Crédito", "Excluir Processos" })
        AAdd(aBotao, { "PESQUISA",              {|| U_CAOAPROV() }, "Cartas de Crédito", "Visualizar Processos" })
        */


		AAdd(aBotao, { "PESQUISA",              {|| U_HubMn4() }, "Cartas de Crédito", "Incluir BLs" })


        /*
        AAdd(aBotao, { "PESQUISA",              {|| U_CAOABLA() }, "Cartas de Crédito", "Alterar BLs" })
        AAdd(aBotao, { "PESQUISA",              {|| U_CAOABLE() }, "Cartas de Crédito", "Excluir BLs" })
        AAdd(aBotao, { "PESQUISA",              {|| U_CAOABLV() }, "Cartas de Crédito", "Visualizar BLs" })
        */


	ElseIf cParam == "EXCLUI_BOTAO"
	ElseIf cParam == "VISUAL_BOTAO"
	ElseIf cParam == "INCLUI_TELA"
	ElseIf cParam == "ALTERA_TELA"
	ElseIf cParam == "VISUAL_TELA"
	ElseIf cParam == "EXCLUI_TELA"
	ElseIf cParam == "COLUNAS"
	ElseIf cParam == "GRAVA_TRB"
	ElseIf cParam == "GRAVA_CARTA"

	ElseIf cParam == "INCLUI_VALID"
		Return .T.
	ElseIf cParam == "ALTERA_VALID"
		Return .T.
	Endif

RETURN Nil


User Function HubMn1()
	Local aArea         := FWGetArea()
	Local nCorFundo     := RGB(238, 238, 238)
	Local nJanAltura    := 204 //Aumentei a altura da janela
	Local nJanLargur    := 242
	Local cJanTitulo    := 'Menu'
	Local lDimPixels    := .T.
	Local lCentraliz    := .T.
	Local nObjLinha     := 0
	Local nObjColun     := 0
	Local nObjLargu     := 0
	Local nObjAltur     := 0
	Private cFontNome   := 'Tahoma'
	Private oFontPadrao := TFont():New(cFontNome, , -12)
	Private oDialogPvt
	Private bBlocoIni   := {|| /*fSuaFuncao()*/ } //Aqui voce pode acionar funcoes customizadas que irao ser acionadas ao abrir a dialog
	//objeto0
	Private oBtnObj0
	Private cBtnObj0    := 'Incluir PO'
	Private bBtnObj0    := {|| U_CAOA2POI() }
	//objeto1
	Private oBtnObj1
	Private cBtnObj1    := 'Visualizar PO'
	Private bBtnObj1    := {|| U_CAOA2POA() }
	//objeto2
	Private oBtnObj2
	Private cBtnObj2    := 'Alterar PO'
	Private bBtnObj2    := {|| U_CAOA2POE() }
	//objeto3
	Private oBtnObj3
	Private cBtnObj3    := 'Excluir PO'
	Private bBtnObj3    := {|| U_CAOA2POV() }

	//Cria a dialog
	oDialogPvt := TDialog():New(0, 0, nJanAltura, nJanLargur, cJanTitulo, , , , , , nCorFundo, , , lDimPixels)

	//objeto0 - usando a classe TButton
	nObjLinha := 10
	nObjColun := 10
	nObjLargu := 100
	nObjAltur := 15
	oBtnObj0  := TButton():New(nObjLinha, nObjColun, cBtnObj0, oDialogPvt, bBtnObj0, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)
	oBtnObj0:SetCSS("TButton { font: bold; background-color: qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #3DAFCC, stop: 1 #0D9CBF); color: #FFFFFF; border-width: 1px; border-style: solid; border-radius: 3px; border-color: #369CB5; }TButton:focus { padding:0px; outline-width:1px; outline-style:solid; outline-color: #51DAFC; outline-radius:3px; border-color:#369CB5;}TButton:hover { color: #FFFFFF; background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #3DAFCC, stop: 1 #1188A6); border-width: 1px; border-style: solid; border-radius: 3px; border-color: #369CB5; }TButton:pressed { color: #FFF; background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #1188A6, stop: 1 #3DAFCC); border-width: 1px; border-style: solid; border-radius: 3px; border-color: #369CB5; }TButton:disabled { color: #FFFFFF; background-color: #4CA0B5; }")

	//objeto1 - usando a classe TButton
	nObjLinha := 35
	nObjColun := 10
	nObjLargu := 100
	nObjAltur := 15
	oBtnObj1  := TButton():New(nObjLinha, nObjColun, cBtnObj1, oDialogPvt, bBtnObj1, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)

	//objeto2 - usando a classe TButton
	nObjLinha := 60
	nObjColun := 10
	nObjLargu := 100
	nObjAltur := 15
	oBtnObj2  := TButton():New(nObjLinha, nObjColun, cBtnObj2, oDialogPvt, bBtnObj2, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)

	//objeto3 - usando a classe TButton
	nObjLinha := 85
	nObjColun := 10
	nObjLargu := 100
	nObjAltur := 15
	oBtnObj3  := TButton():New(nObjLinha, nObjColun, cBtnObj3, oDialogPvt, bBtnObj3, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)
	oBtnObj3:SetCSS("TButton { font: bold; background-color: qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #FF4444, stop: 1 #CC0000); color: #FFFFFF; border-width: 1px; border-style: solid; border-radius: 3px; border-color: #CC0000; }TButton:focus { padding:0px; outline-width:1px; outline-style:solid; outline-color: #FF6666; outline-radius:3px; border-color:#CC0000;}TButton:hover { color: #FFFFFF; background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #FF6666, stop: 1 #CC0000); border-width: 1px; border-style: solid; border-radius: 3px; border-color: #CC0000; }TButton:pressed { color: #FFF; background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #CC0000, stop: 1 #FF4444); border-width: 1px; border-style: solid; border-radius: 3px; border-color: #CC0000; }TButton:disabled { color: #FFFFFF; background-color: #FF6666; }")

	//Ativa e exibe a janela
	oDialogPvt:Activate(, , , lCentraliz, , , bBlocoIni)

	FWRestArea(aArea)

Return Nil


User Function HubMn2()
	Local aArea         := FWGetArea()
	Local nCorFundo     := RGB(238, 238, 238)
	Local nJanAltura    := 204 //Aumentei a altura da janela
	Local nJanLargur    := 242
	Local cJanTitulo    := 'Menu'
	Local lDimPixels    := .T.
	Local lCentraliz    := .T.
	Local nObjLinha     := 0
	Local nObjColun     := 0
	Local nObjLargu     := 0
	Local nObjAltur     := 0
	Private cFontNome   := 'Tahoma'
	Private oFontPadrao := TFont():New(cFontNome, , -12)
	Private oDialogPvt
	Private bBlocoIni   := {|| /*fSuaFuncao()*/ } //Aqui voce pode acionar funcoes customizadas que irao ser acionadas ao abrir a dialog
	//objeto0
	Private oBtnObj0
	Private cBtnObj0    := 'Incluir Despesas'
	Private bBtnObj0    := {|| U_CAOADESI() }
	//objeto1
	Private oBtnObj1
	Private cBtnObj1    := 'Visualizar Despesas'
	Private bBtnObj1    := {|| U_CAOADESV() }
	//objeto2
	Private oBtnObj2
	Private cBtnObj2    := 'Alterar Despesas'
	Private bBtnObj2    := {|| U_CAOADESA() }
	//objeto3
	Private oBtnObj3
	Private cBtnObj3    := 'Excluir Despesas'
	Private bBtnObj3    := {|| U_CAOADESE() }

	//Cria a dialog
	oDialogPvt := TDialog():New(0, 0, nJanAltura, nJanLargur, cJanTitulo, , , , , , nCorFundo, , , lDimPixels)

	//objeto0 - usando a classe TButton
	nObjLinha := 10
	nObjColun := 10
	nObjLargu := 100
	nObjAltur := 15
	oBtnObj0  := TButton():New(nObjLinha, nObjColun, cBtnObj0, oDialogPvt, bBtnObj0, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)
	oBtnObj0:SetCSS("TButton { font: bold; background-color: qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #3DAFCC, stop: 1 #0D9CBF); color: #FFFFFF; border-width: 1px; border-style: solid; border-radius: 3px; border-color: #369CB5; }TButton:focus { padding:0px; outline-width:1px; outline-style:solid; outline-color: #51DAFC; outline-radius:3px; border-color:#369CB5;}TButton:hover { color: #FFFFFF; background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #3DAFCC, stop: 1 #1188A6); border-width: 1px; border-style: solid; border-radius: 3px; border-color: #369CB5; }TButton:pressed { color: #FFF; background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #1188A6, stop: 1 #3DAFCC); border-width: 1px; border-style: solid; border-radius: 3px; border-color: #369CB5; }TButton:disabled { color: #FFFFFF; background-color: #4CA0B5; }")

	//objeto1 - usando a classe TButton
	nObjLinha := 35
	nObjColun := 10
	nObjLargu := 100
	nObjAltur := 15
	oBtnObj1  := TButton():New(nObjLinha, nObjColun, cBtnObj1, oDialogPvt, bBtnObj1, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)

	//objeto2 - usando a classe TButton
	nObjLinha := 60
	nObjColun := 10
	nObjLargu := 100
	nObjAltur := 15
	oBtnObj2  := TButton():New(nObjLinha, nObjColun, cBtnObj2, oDialogPvt, bBtnObj2, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)

	//objeto3 - usando a classe TButton
	nObjLinha := 85
	nObjColun := 10
	nObjLargu := 100
	nObjAltur := 15
	oBtnObj3  := TButton():New(nObjLinha, nObjColun, cBtnObj3, oDialogPvt, bBtnObj3, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)
	oBtnObj3:SetCSS("TButton { font: bold; background-color: qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #FF4444, stop: 1 #CC0000); color: #FFFFFF; border-width: 1px; border-style: solid; border-radius: 3px; border-color: #CC0000; }TButton:focus { padding:0px; outline-width:1px; outline-style:solid; outline-color: #FF6666; outline-radius:3px; border-color:#CC0000;}TButton:hover { color: #FFFFFF; background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #FF6666, stop: 1 #CC0000); border-width: 1px; border-style: solid; border-radius: 3px; border-color: #CC0000; }TButton:pressed { color: #FFF; background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #CC0000, stop: 1 #FF4444); border-width: 1px; border-style: solid; border-radius: 3px; border-color: #CC0000; }TButton:disabled { color: #FFFFFF; background-color: #FF6666; }")

	//Ativa e exibe a janela
	oDialogPvt:Activate(, , , lCentraliz, , , bBlocoIni)

	FWRestArea(aArea)

Return Nil


User Function HubMn3()
	Local aArea         := FWGetArea()
	Local nCorFundo     := RGB(238, 238, 238)
	Local nJanAltura    := 204 //Aumentei a altura da janela
	Local nJanLargur    := 242
	Local cJanTitulo    := 'Menu'
	Local lDimPixels    := .T.
	Local lCentraliz    := .T.
	Local nObjLinha     := 0
	Local nObjColun     := 0
	Local nObjLargu     := 0
	Local nObjAltur     := 0
	Private cFontNome   := 'Tahoma'
	Private oFontPadrao := TFont():New(cFontNome, , -12)
	Private oDialogPvt
	Private bBlocoIni   := {|| /*fSuaFuncao()*/ } //Aqui voce pode acionar funcoes customizadas que irao ser acionadas ao abrir a dialog
	//objeto0
	Private oBtnObj0
	Private cBtnObj0    := 'Incluir Processos'
	Private bBtnObj0    := {|| U_CAOAPROI() }
	//objeto1
	Private oBtnObj1
	Private cBtnObj1    := 'Visualizar Processos'
	Private bBtnObj1    := {|| U_CAOAPROV() }
	//objeto2
	Private oBtnObj2
	Private cBtnObj2    := 'Alterar Processos'
	Private bBtnObj2    := {|| U_CAOAPROA() }
	//objeto3
	Private oBtnObj3
	Private cBtnObj3    := 'Excluir Processos'
	Private bBtnObj3    := {|| U_CAOAPROE() }

	//Cria a dialog
	oDialogPvt := TDialog():New(0, 0, nJanAltura, nJanLargur, cJanTitulo, , , , , , nCorFundo, , , lDimPixels)

	//objeto0 - usando a classe TButton
	nObjLinha := 10
	nObjColun := 10
	nObjLargu := 100
	nObjAltur := 15
	oBtnObj0  := TButton():New(nObjLinha, nObjColun, cBtnObj0, oDialogPvt, bBtnObj0, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)
	oBtnObj0:SetCSS("TButton { font: bold; background-color: qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #3DAFCC, stop: 1 #0D9CBF); color: #FFFFFF; border-width: 1px; border-style: solid; border-radius: 3px; border-color: #369CB5; }TButton:focus { padding:0px; outline-width:1px; outline-style:solid; outline-color: #51DAFC; outline-radius:3px; border-color:#369CB5;}TButton:hover { color: #FFFFFF; background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #3DAFCC, stop: 1 #1188A6); border-width: 1px; border-style: solid; border-radius: 3px; border-color: #369CB5; }TButton:pressed { color: #FFF; background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #1188A6, stop: 1 #3DAFCC); border-width: 1px; border-style: solid; border-radius: 3px; border-color: #369CB5; }TButton:disabled { color: #FFFFFF; background-color: #4CA0B5; }")

	//objeto1 - usando a classe TButton
	nObjLinha := 35
	nObjColun := 10
	nObjLargu := 100
	nObjAltur := 15
	oBtnObj1  := TButton():New(nObjLinha, nObjColun, cBtnObj1, oDialogPvt, bBtnObj1, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)

	//objeto2 - usando a classe TButton
	nObjLinha := 60
	nObjColun := 10
	nObjLargu := 100
	nObjAltur := 15
	oBtnObj2  := TButton():New(nObjLinha, nObjColun, cBtnObj2, oDialogPvt, bBtnObj2, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)

	//objeto3 - usando a classe TButton
	nObjLinha := 85
	nObjColun := 10
	nObjLargu := 100
	nObjAltur := 15
	oBtnObj3  := TButton():New(nObjLinha, nObjColun, cBtnObj3, oDialogPvt, bBtnObj3, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)
	oBtnObj3:SetCSS("TButton { font: bold; background-color: qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #FF4444, stop: 1 #CC0000); color: #FFFFFF; border-width: 1px; border-style: solid; border-radius: 3px; border-color: #CC0000; }TButton:focus { padding:0px; outline-width:1px; outline-style:solid; outline-color: #FF6666; outline-radius:3px; border-color:#CC0000;}TButton:hover { color: #FFFFFF; background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #FF6666, stop: 1 #CC0000); border-width: 1px; border-style: solid; border-radius: 3px; border-color: #CC0000; }TButton:pressed { color: #FFF; background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #CC0000, stop: 1 #FF4444); border-width: 1px; border-style: solid; border-radius: 3px; border-color: #CC0000; }TButton:disabled { color: #FFFFFF; background-color: #FF6666; }")

	//Ativa e exibe a janela
	oDialogPvt:Activate(, , , lCentraliz, , , bBlocoIni)

	FWRestArea(aArea)

Return Nil



User Function HubMn4()
	Local aArea         := FWGetArea()
	Local nCorFundo     := RGB(238, 238, 238)
	Local nJanAltura    := 204 //Aumentei a altura da janela
	Local nJanLargur    := 242
	Local cJanTitulo    := 'Menu'
	Local lDimPixels    := .T.
	Local lCentraliz    := .T.
	Local nObjLinha     := 0
	Local nObjColun     := 0
	Local nObjLargu     := 0
	Local nObjAltur     := 0
	Private cFontNome   := 'Tahoma'
	Private oFontPadrao := TFont():New(cFontNome, , -12)
	Private oDialogPvt
	Private bBlocoIni   := {|| /*fSuaFuncao()*/ } //Aqui voce pode acionar funcoes customizadas que irao ser acionadas ao abrir a dialog
	//objeto0
	Private oBtnObj0
	Private cBtnObj0    := 'Incluir BLs'
	Private bBtnObj0    := {|| U_CAOABLI() }
	//objeto1
	Private oBtnObj1
	Private cBtnObj1    := 'Visualizar BLs'
	Private bBtnObj1    := {|| U_CAOABLV() }
	//objeto2
	Private oBtnObj2
	Private cBtnObj2    := 'Alterar BLs'
	Private bBtnObj2    := {|| U_CAOABLA() }
	//objeto3
	Private oBtnObj3
	Private cBtnObj3    := 'Excluir BLs'
	Private bBtnObj3    := {|| U_CAOABLE() }

	//Cria a dialog
	oDialogPvt := TDialog():New(0, 0, nJanAltura, nJanLargur, cJanTitulo, , , , , , nCorFundo, , , lDimPixels)

	//objeto0 - usando a classe TButton
	nObjLinha := 10
	nObjColun := 10
	nObjLargu := 100
	nObjAltur := 15
	oBtnObj0  := TButton():New(nObjLinha, nObjColun, cBtnObj0, oDialogPvt, bBtnObj0, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)
	oBtnObj0:SetCSS("TButton { font: bold; background-color: qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #3DAFCC, stop: 1 #0D9CBF); color: #FFFFFF; border-width: 1px; border-style: solid; border-radius: 3px; border-color: #369CB5; }TButton:focus { padding:0px; outline-width:1px; outline-style:solid; outline-color: #51DAFC; outline-radius:3px; border-color:#369CB5;}TButton:hover { color: #FFFFFF; background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #3DAFCC, stop: 1 #1188A6); border-width: 1px; border-style: solid; border-radius: 3px; border-color: #369CB5; }TButton:pressed { color: #FFF; background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #1188A6, stop: 1 #3DAFCC); border-width: 1px; border-style: solid; border-radius: 3px; border-color: #369CB5; }TButton:disabled { color: #FFFFFF; background-color: #4CA0B5; }")

	//objeto1 - usando a classe TButton
	nObjLinha := 35
	nObjColun := 10
	nObjLargu := 100
	nObjAltur := 15
	oBtnObj1  := TButton():New(nObjLinha, nObjColun, cBtnObj1, oDialogPvt, bBtnObj1, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)

	//objeto2 - usando a classe TButton
	nObjLinha := 60
	nObjColun := 10
	nObjLargu := 100
	nObjAltur := 15
	oBtnObj2  := TButton():New(nObjLinha, nObjColun, cBtnObj2, oDialogPvt, bBtnObj2, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)

	//objeto3 - usando a classe TButton
	nObjLinha := 85
	nObjColun := 10
	nObjLargu := 100
	nObjAltur := 15
	oBtnObj3  := TButton():New(nObjLinha, nObjColun, cBtnObj3, oDialogPvt, bBtnObj3, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)
	oBtnObj3:SetCSS("TButton { font: bold; background-color: qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #FF4444, stop: 1 #CC0000); color: #FFFFFF; border-width: 1px; border-style: solid; border-radius: 3px; border-color: #CC0000; }TButton:focus { padding:0px; outline-width:1px; outline-style:solid; outline-color: #FF6666; outline-radius:3px; border-color:#CC0000;}TButton:hover { color: #FFFFFF; background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #FF6666, stop: 1 #CC0000); border-width: 1px; border-style: solid; border-radius: 3px; border-color: #CC0000; }TButton:pressed { color: #FFF; background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #CC0000, stop: 1 #FF4444); border-width: 1px; border-style: solid; border-radius: 3px; border-color: #CC0000; }TButton:disabled { color: #FFFFFF; background-color: #FF6666; }")

	//Ativa e exibe a janela
	oDialogPvt:Activate(, , , lCentraliz, , , bBlocoIni)

	FWRestArea(aArea)

Return Nil
