#Include "TOTVS.CH"
#Include "TopConn.CH"
#Include "RESTFUL.CH"
#Include "RWMAKE.Ch"
#Include "TBICONN.CH"
#Include "Parmtype.ch"
#Include "PROTHEUS.CH"
#Include "FWMBROWSE.CH"
#INCLUDE "APWEBSRV.CH"

/*/{Protheus.doc} ZEICF026
Informar CFOP em Lote na DUIMP
@author 	A.Carlos
@since 		28/01/2026
@version 	undefined
@param		_lJob
@type 		User Function
@client   	CAOA 
@return   	
@project 	Interfaces_PortalV3_v2 x Protheus v2
*/
User Function ZEICF026()

    Local aArea         := FwGetArea()
    Local nCorFundo     := RGB(238, 238, 238)
    Local nJanAltura    := 120
    Local nJanLargur    := 320
    Local cJanTitulo    := 'Informar CFOP em Lote.'
    Local lDimPixels    := .T.
    Local lCentraliz    := .T.
    Local nObjLinha     := 0
    Local nObjColun0    := 0 //Posição coluna Botão Gerar relatório
    Local nObjColun1    := 0 //Posição coluna Botão Cancelar
    Local nObjColun2    := 0 //Posição coluna Radio
    Local nObjLargu     := 0
    
    Private cFontNome := 'Tahoma'
    Private oFontPadrao := TFont():New(cFontNome, , -12)
    Private oDialogPvt //Objeto da tela
    Private bBlocoIni := {|| /*SuaFuncaoAqui*/ } //Aqui voce pode adicionar funcoes customizadas que irao ser adicionadas ao abrir a dialog. //Preciso tester isso

    //Objeto Radio
    Private oRadCores
    Private nRadOpc := 1 //Opções permitidas para selecionar ?  
    Private aRadItens := {"Todos", "NCM", "PO"}
    
    //Objeto0 Botão Confirmar
    Private oBtnObj0
    Private cBtnObj0 := 'OK'
    Private bBtnObj0 := {|| zOpc(nRadOpc), oDialogPvt:End()}
        
    //Objeto1 Botão Cancelar
    Private oBtnObj1
    Private cBtnObj1 := 'Cancelar'
    Private bBtnObj1 := {|| oDialogPvt:End() }  //Encerra tela

    //Criar a Dialog
    oDialogPvt := TDialog():New(0 , 0, nJanAltura, nJanLargur, cJanTitulo,/*[ uParam6 ]*/,/*[ uParam7 ]*/,/*[ uParam8 ]*/,/* [ uParam9 ]*/,/*[ nClrText ]*/, nCorFundo,/*[ uParam12 ]*/,/*[ oWnd ]*/, lDimPixels )

        //Menu com opções do Radio
        nObjLinha   := 10
        nObjColun2  := 14
        nObjLargu   := 140
        nObjAltur   := 0 //Irá atualizar o lAutoHeight
        oRadCores   := TRadMenu():New (nObjLInha, nObjColun2, aRadItens, {|u|Iif (Pcount()==0,nRadOpc,nRadOpc:=u)}, oDialogPvt,  /*uParam6*/, /*bChange*/, /*nClrText*/, /*nClrPane*/, /*cMsg*/, /*uParam11*/, /*bWhen*/, nObjLargu, nObjAltur, /*bValid*/, /*uParam16*/, lDimPixels, .T.)
        oRadCores:oFont := oFontPadrao

        //Criando botão GERAR RELATÓRIO com Classe TButton
        nObjLargu   := 50
        nObjAltur   := 15
        nObjLinha   := ((nJanAltura/2) - (nObjAltur + 6))
        nObjColun0  := ((nJanLargur/2) - (nObjLargu + 2)) //nJanLargur -> (160 - 52) = 107
        oBtnObj0    := TButton():New(nObjLinha, nObjColun0, cBtnObj0, oDialogPvt, bBtnObj0, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)
        oBtnObj0:SetCSS("TButton {  font: bold; background-color: qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #3DAFCC, stop: 1 #0D9CBF);    color: #FFFFFF;     border-width: 1px;     border-style: solid;     border-radius: 3px;     border-color: #369CB5; }TButton:focus {    padding:0px; outline-width:1px; outline-style:solid; outline-color: #51DAFC; outline-radius:3px; border-color:#369CB5;}TButton:hover {    color: #FFFFFF;     background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #3DAFCC, stop: 1 #1188A6);    border-width: 1px;     border-style: solid;     border-radius: 3px;     border-color: #369CB5; }TButton:pressed {    color: #FFF;     background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #1188A6, stop: 1 #3DAFCC);    border-width: 1px;     border-style: solid;     border-radius: 3px;     border-color: #369CB5; }TButton:disabled {    color: #FFFFFF;     background-color: #4CA0B5; }")

        //Criando botão CANCELAR com Classe TButton
        nObjLargu   := 50
        nObjAltur   := 15
        nObjLinha   := ((nJanAltura/2) - (nObjAltur + 6))
        nObjColun1  := ((nObjColun0-4) - (nObjLargu+2)) //nJanLargur ->  = 43
        oBtnObj1    := TButton():New(nObjLinha, nObjColun1, cBtnObj1, oDialogPvt, bBtnObj1, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)

    oDialogPvt:Activate(, , , lCentraliz, , , bBlocoIni)

    FWRestarea(aArea)
Return     

/*
=====================================================================================
Programa.:              ZEICF026
Autor....:              CAOA - A.Carlos
Data.....:              28/01/26
Descricao / Objetivo:   Chamar rotina CFOP em lote
Doc. Origem:            GAP526
Solicitante:            
Uso......:              
Obs......:               
=====================================================================================
*/

Static Function zOpc(nRadOpc)
 
   Do Case
        Case nRadOpc == 1 //--Todos
            FWMsgRun( ,{|| RTODOS() } ,"Carregando todos cfops !" ,"Por favor aguarde...")
        Case nRadOpc == 2 //--NCM
            FWMsgRun( ,{|| RNCM() } ,"Carregando cfops por NCM !" ,"Por favor aguarde...")
        Case nRadOpc == 3 //--PO
            FWMsgRun( ,{|| RPO() } ,"Carregando Carregando cfops por PO !" ,"Por favor aguarde...")
    EndCase

Return


/*
=====================================================================================
Programa.:              ZEICF026
Autor....:              CAOA - A.Carlos
Data.....:              28/01/26
Descricao / Objetivo:   Informar CFOP em lote -> Todos
Doc. Origem:            GAP526
Solicitante:            
Uso......:              
Obs......:               
=====================================================================================
*/

Static Function INFCFOP()
Local aObjects  := {}, aInfo := {}, aPos := {}
Local aSizeHalf := MsAdvSize(.f.)  // Tamanho Maximo da Janela (.t.=TOOLBAR,.f.=SEM TOOLBAR)
Local cOper := ""

aInfo := { aSizeHalf[ 1 ], aSizeHalf[ 2 ], aSizeHalf[ 3 ], aSizeHalf[ 4 ], 3, 3 } // Tamanho total da tela
aAdd( aObjects, { 0 , 15 , .T. , .F. } ) // Topo
aAdd( aObjects, { 0 ,  0 , .T. , .T. } ) // ListBox Movimentacoes Externas
aAdd( aObjects, { 0 , 80 , .T. , .F. } ) // ListBox Movimentacoes Internas / Atendimentos
aAdd( aObjects, { 0 , 35 , .T. , .F. } ) // Rodape
aPos := MsObjSize( aInfo, aObjects )

	// ------- //
	//   CFOP  //
	// ------- //
	@ aPos[1,1] - 003, aPos[1,4] + 001 TO aPos[1,1] + 015, aPos[1,4] - 055 LABEL (" " + "Informar CFOP " + " ")  PIXEL // CFOP
	@ aPos[1,1] + 004, aPos[1,4] + 006 SAY "Operação" SIZE 30,08   PIXEL COLOR CLR_BLUE // CFOP

    @ aPos[1,1] + 003, aPos[1,4] + 027 MSGET oPesq VAR cOper PICTURE "@!" F3 "SWZ" 
Return




/*
=====================================================================================
Programa.:              ZEICF026
Autor....:              CAOA - A.Carlos
Data.....:              28/01/26
Descricao / Objetivo:   Chamar rotina CFOP em lote -> Todos
Doc. Origem:            GAP526
Solicitante:            
Uso......:              
Obs......:               
=====================================================================================
*/

Static Function RTODOS()
 


Return


/*
=====================================================================================
Programa.:              ZEICF026
Autor....:              CAOA - A.Carlos
Data.....:              28/01/26
Descricao / Objetivo:   Chamar rotina CFOP em lote -> NCM
Doc. Origem:            GAP526
Solicitante:            
Uso......:              
Obs......:               
=====================================================================================
*/

Static Function RNCM()
 


Return


/*
=====================================================================================
Programa.:              ZEICF026
Autor....:              CAOA - A.Carlos
Data.....:              28/01/26
Descricao / Objetivo:   Chamar rotina CFOP em lote -> PO
Doc. Origem:            GAP526
Solicitante:            
Uso......:              
Obs......:               
=====================================================================================
*/

Static Function RPO()
 


Return
