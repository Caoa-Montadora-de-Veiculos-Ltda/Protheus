#Include 'Protheus.ch'
#Include 'TopConn.ch'
#INCLUDE "TBICONN.CH"
#include "rwmake.ch"
#include "TOTVS.ch"
#INCLUDE "DIALOG.CH"
#INCLUDE "FONT.CH"
#INCLUDE "DBSTRUCT.CH"
#INCLUDE "MSGRAPHI.CH"
#INCLUDE "AvPrint.ch"
#INCLUDE "FWBROWSE.CH"
#INCLUDE "FWFILTER.CH"
#Include "FWMVCDef.ch"

#define CRLF chr(13) + chr(10) 

/*/{Protheus.doc} ZPECF042
@param  	
@author 	   CAOA - Sandro Ferreira
@version  	V.01
@since  	   11/12/2024
@return  	NIL
@obs        Tela chamda de Lousa 
@project
@history    Seleciona Tipos de Pedidos.   
                     Z00 = Tipo de Pedido
                     Z02 = Tipo de Venda
                     Z03 = Rang do Picking
                     Z04 = De Para RgLog
                     Z06 = Consulta Armazem 02
                     Z07 = Tipos de Pedidos que não agrupa picking

            GAP720   |  Tela de Pedido Peças |  DAC-Denilso 20/10/2026
                        Permitir que o Ranking seja incluido com código de rankings existentes Ranking 
                        GAP720 Neste GAP foi atualizado priorizar o GAP766 onde foi ajustado DAC-Denilso 20/10/2026

/*/
User Function ZPECF042()

Local aStru      As Array //Fields Struct
Local aStruct    As Array //Fields Struct
Local aBrow      As Array //Browse Columns
Local aFilter    As Array //Filter Array
Local nOrder     As Numeric //Order
Local nUlt       := 0
Local nPos       AS Numeric //Loop Control
//Local _cFilial   := cValToChar(cFilant)
//Local _cFilFR    := SUBSTR(_cFilial,1,6)+Space(04)
//Local _cCodTot   := ""
Local _aVlMin    := {}
//Local nX         As Numeric //Loop Control
//Local lExecuta  := SuperGetMV( "CMV_PEC053"  ,,.F.) //Se .T. não pode usar

Private _cTipoPedSeg  := GetMV( "CMV_PEC010" )   //Grupo a ser aplicado no desconto do Tipo Seguro
Private _cTipoPedEme  := GetMV( "CMV_PEC011" )   //Grupo a ser aplicado no desconto do Tipo Emergencial
//Private _nDesSeg      := GetMV( "CMV_PEC012" )   //% a ser aplicado no desconto do Tipo Seguro
//Private _nAcrsEmer    := GetMV( "CMV_PEC013" )   //% a ser aplicado no acréscimo do Tipo Emergencial

Private _nVLMINF   := 0    //Valor numerico mi­nimo para faturamento GetMV( "CAOAFTMNOR" )
Private _nDesSeg   := "0"
Private _nAcrsEmer := "0"
Private _cChave	 := "ZPECF042"
Private _cChave008 := "ZPECF008"
Private cFilAnt	 := xFilial("VS1")
Private cTabela   := "ZL"   // Código da tabela na SX5 (Exemplo: Z1)
Private cMotivo    := ""    //Chave da tabela SX5
Private cConteud   := ""    //Conteúdo da tabela SX5

Private aParametro := {}

Private oBrowse 		:= FWMBrowse():New()

   IF U_ZGENUSER( RetCodUsr() ,"ZPECF042",.T.) = .F. 
	   RETURN .F. 
   ENDIF

   aStruct := {}
   //			       { Alias , Campo        , Tipo	, Titulo                  , Tamanho                  , Decimal	                 , Pict   , Browse	}
// Aadd( aCampos , { ""	 	, "QTD_ATUAL"  , "N"  	, "Saldo Atual"           , 13	  	                 , 0			                 ,        , .T.    } )
   Aadd( aStruct , { ""    , "NUMREG"     , "N"    , "R_E_C_N_O_"            , 12                       , 0                        ,        , .F.    } ) //Numero Registro
   AAdd( aStruct , { "VX5" , "VX5_CODIGO" , "C"    , "Cod. Totvs"            , TamSX3("VX5_CODIGO")[01] , TamSX3("VX5_CODIGO")[02] ,        , .T.    } ) //Codigo Totvs
   AAdd( aStruct , { "VX5" , "VX5_DESCRI" , "C"    , "Descrição"             , TamSX3("VX5_DESCRI")[01] , TamSX3("VX5_DESCRI")[02] ,        , .T.    } ) //Descrição
   AAdd( aStruct , { "MH2" , "MH2_TIPO"   , "C"    , "Tipo de Venda"         , TamSX3("MH2_TIPO"  )[01] , TamSX3("MH2_TIPO"  )[02] ,        , .T.    } ) //Tipo de Venda
   AAdd( aStruct , { "VS1" , "VS1_XPICKI" , "C"    , "Agrupa Picking"        , TamSX3("VS1_XPICKI")[01] , TamSX3("VS1_XPICKI")[02] ,        , .T.    } ) //Agrupa Picking
   AAdd( aStruct , { "CO3" , "CO3_RANK"   , "C"    , "Rank Prioridade"       , TamSX3("CO3_RANK"  )[01] , TamSX3("CO3_RANK"  )[02] ,        , .T.    } ) //Rank Prioridade
   AAdd( aStruct , { "AB8" , "AB8_LOCAL"  , "C"    , "Cons. Arm. 02"         , TamSX3("AB8_LOCAL" )[01] , TamSX3("AB8_LOCAL" )[02] ,        , .T.    } ) //Armazem Picking
   AAdd( aStruct , { "AA3" , "AA3_STAANT" , "C"    , "Cod. Integração RGLOG" , TamSX3("AA3_STAANT")[01] , TamSX3("AA3_STAANT")[02] ,        , .T.    } ) //Codigo de Integração RGLOG
   AAdd( aStruct , { ""    , "PACRESC"    , "C"    , "% Acrescimo"           , 03                       , 00                       ,"999"   , .T.    } ) //Codigo de Integração RGLOG
   AAdd( aStruct , { ""    , "PDECRES"    , "C"    , "% Desconto"            , 03                       , 00                       ,"999"   , .T.    } ) //Codigo de Integração RGLOG
   AAdd( aStruct , { ""    , "VALMIN"     , "N"    , "Val.Minimo Picking"    , 06                       , 00                       ,"999999", .T.    } ) //Valor Mínimo para Faturamento

   //Set Columns
	aBrow	:= {}	// Apresenta no Brows
   aStru	:= {}	// Estrutura do Banco
   For nPos := 1 To Len(aStruct)

		If aStruct[nPos,Len(aStruct[nPos])]	//Valida se a coluna irá para o Browse

            Aadd(aBrow,{   aStruct[nPos,4],;	//titulo
                           aStruct[nPos,2],;	//campo
                           aStruct[nPos,3],;	//tipo
                           aStruct[nPos,5],;	//tamanho    
                           aStruct[nPos,6],;	//decimal
                           aStruct[nPos,7],;	//pict
                           "";					//Combo
                        })

        Endif

        Aadd(aStru, { aStruct[nPos,02], aStruct[nPos,03], aStruct[nPos,05], aStruct[nPos,06] })

   Next

   aFilter  := {}

   //Instance of Temporary Table
   oTempTable := FWTemporaryTable():New()
   //Set Fields
   oTempTable:SetFields(aStru)
   //Set Indexes
   oTempTable:AddIndex("INDEX1", { "VX5_CODIGO", "CO3_RANK"} )

    //Create
   oTempTable:Create()
   cAliasTMP := oTemptable:GetAlias()

   aHeadCols := {}
   aAccounts := {}
   cQuery := ""
   cAliasQry := GetNextAlias()
   
   For nPos := 1 To Len(aBrow)

		_xValor := aBrow[nPos,2]                       // Nome do campo
		oColumn := FWBrwColumn():New()
   	oColumn:SetData(&("{ ||" + _xValor + " }"))    // Associa campo ao browse
		oColumn:SetTitle(aBrow[nPos,1])				     // Título da coluna
		oColumn:SetSize(aBrow[nPos,4])				     // Tamanho
		oColumn:SetDecimal(aBrow[nPos,5])			     // Casas decimais
		oColumn:SetPicture(aBrow[nPos,6])			     // Máscara
		oColumn:SetEdit(.F.)						           // Permite edição (se necessário)
		oColumn:nAlign := 0                            // Alinhamento (0 = Esquerda, 1 = Centro, 2 = Direita)
		oBrowse:SetColumns({oColumn})

	Next

   //Busca os tipos de pedidos na VX5
   cQuery := "SELECT VX5.VX5_CHAVE, VX5.VX5_CODIGO, VX5.VX5_DESCRI "
   cQuery += "FROM " + RetSqlName("VX5") + " VX5 "
   cQuery += "WHERE VX5.VX5_FILIAL = '" + FWxFILIAL("VX5") + "' "
   cQuery += "  AND VX5.D_E_L_E_T_ = ' ' AND VX5.VX5_CHAVE = 'Z00'"
   cQuery += "ORDER BY VX5.VX5_CHAVE, VX5.VX5_CODIGO "
 
   cQuery := ChangeQuery(cQuery)
 
   PlsQuery(cQuery, cAliasQry)
 
   nOrder := 01

   // valor mínimo para geração de Picking tabela Z07
   DBSelectArea(cAliasTMP) // adicionado a seleção da área
   (cAliasQry)->(DbGoTop())
   While !(cAliasQry)->(Eof())
      cMotivo := Alltrim((cAliasQry)->VX5_CODIGO) 
      _aVlMin := FWGetSX5(cTabela,cMotivo) 
      IF Len(_aVlMin) > 0
         _nVLMINF := Val(_aVlMin[1][4])
      ENDIF
      //Add Temporary Table
      If (RecLock(cAliasTMP, .T.))
         (cAliasTMP)->NUMREG      := nOrder
         //(cAliasTMP)->VX5_CHAVE  := (cAliasQry)->VX5_CHAVE
         (cAliasTMP)->VX5_CODIGO := (cAliasQry)->VX5_CODIGO  
   	   (cAliasTMP)->VX5_DESCRI := (cAliasQry)->VX5_DESCRI
    	   (cAliasTMP)->VALMIN     := _nVLMINF       
         (cAliasTMP)->(MsUnlock())
      EndIf
      _nVLMINF := 0
      _aVlMin  := {}
      nOrder ++
      (cAliasQry)->(DBSkip())
   EndDo
 
   //Inicio Tipo de Venda
   //DBSelectArea(cAliasTMP)
   (cAliasTMP)->(DbGoTop())
 
   While !(cAliasTMP)->(Eof())
      //Add Temporary Table
		DbSelectArea("VX5")
		VX5->(DbSetOrder(1))
		VX5->(DbGoTop())

		If ALLTRIM((cAliasTMP)->VX5_CODIGO) $ _cTipoPedSeg 
			If (RecLock(cAliasTMP, .F.))
				(cAliasTMP)->PACRESC := _nAcrsEmer
				(cAliasTMP)->(MsUnlock())
			EndIf
      EndIf

      If ALLTRIM((cAliasTMP)->VX5_CODIGO) $ _cTipoPedEme 
			If (RecLock(cAliasTMP, .F.))
				(cAliasTMP)->PDECRES := _nDesSeg//
				(cAliasTMP)->(MsUnlock())
			EndIf
      EndIf

		If (VX5->(DbSeek(xFilial("VX5")+"Z02"+(cAliasTMP)->VX5_CODIGO)))
			If (RecLock(cAliasTMP, .F.))
				(cAliasTMP)->MH2_TIPO  := VX5->VX5_DESCRI
				(cAliasTMP)->(MsUnlock())
			EndIf
      ENDIF

		//DBSelectArea(cAliasTMP)
      (cAliasTMP)->(DBSkip())
   EndDo

   //Inicio do Agrupa do Picking
  (cAliasTMP)->(DbGoTop())
 
   While !(cAliasTMP)->(Eof())
		VX5->(DbSetOrder(1))
		VX5->(DbGoTop())
		If (VX5->(DbSeek(xFilial("VX5")+"Z07"+(cAliasTMP)->VX5_CODIGO)))
			If (RecLock(cAliasTMP, .F.))
				(cAliasTMP)->VS1_XPICKI  := "Sim"
				(cAliasTMP)->(MsUnlock())
			EndIf
      Else
        	If (RecLock(cAliasTMP, .F.))
				(cAliasTMP)->VS1_XPICKI  := "Não"
				(cAliasTMP)->(MsUnlock())
			EndIf
      ENDIF
      (cAliasTMP)->(DBSkip())
   EndDo

   //Inicio do Rang do Picking
   //DBSelectArea(cAliasTMP)
   (cAliasTMP)->(DbGoTop())
 
   While !(cAliasTMP)->(Eof())
      //Add Temporary Table
		DbSelectArea("VX5")
		VX5->(DbSetOrder(1))
		VX5->(DbGoTop())

		If (VX5->(DbSeek(xFilial("VX5")+"Z03"+(cAliasTMP)->VX5_CODIGO)))
			If (RecLock(cAliasTMP, .F.))
				(cAliasTMP)->CO3_RANK  := VX5->VX5_DESCRI
				(cAliasTMP)->(MsUnlock())
			EndIf
      ENDIF
		//DBSelectArea(cAliasTMP)
      (cAliasTMP)->(DBSkip())
   EndDo

    //Inicio dO DE-PARA RGLOG
   //DBSelectArea(cAliasTMP)
   (cAliasTMP)->(DbGoTop())
 
   While !(cAliasTMP)->(Eof())
      //Add Temporary Table
		//DbSelectArea("VX5")
		VX5->(DbSetOrder(1))
		VX5->(DbGoTop())

		If (VX5->(DbSeek(xFilial("VX5")+"Z04"+(cAliasTMP)->VX5_CODIGO)))
			If (RecLock(cAliasTMP, .F.))
				(cAliasTMP)->AA3_STAANT  := VX5->VX5_DESCRI
				(cAliasTMP)->(MsUnlock())
			EndIf
      ENDIF
		//DBSelectArea(cAliasTMP)
      (cAliasTMP)->(DBSkip())
   EndDo

   //Consulta Armazém 02
   //DBSelectArea(cAliasTMP)
   (cAliasTMP)->(DbGoTop())
 
   While !(cAliasTMP)->(Eof())
      //Add Temporary Table
		//DbSelectArea("VX5")
		VX5->(DbSetOrder(1))
		VX5->(DbGoTop())                                        

		If (VX5->(DbSeek(xFilial("VX5")+"Z06"+(cAliasTMP)->VX5_CODIGO)))
			If (RecLock(cAliasTMP, .F.))
				(cAliasTMP)->AB8_LOCAL  := "Sim"
				(cAliasTMP)->(MsUnlock())
			EndIf
      Else
        	If (RecLock(cAliasTMP, .F.))
				(cAliasTMP)->AB8_LOCAL  := "Não"
				(cAliasTMP)->(MsUnlock())
			EndIf
      ENDIF
		//DBSelectArea(cAliasTMP)
      (cAliasTMP)->(DBSkip())
   EndDo

 

   //Verificar Acréscimo e Decréscimo
   (cAliasTMP)->(DbGoTop())
 
   While !(cAliasTMP)->(Eof())
      //Add Temporary Table
		//DbSelectArea("VX5")
		VX5->(DbSetOrder(1))
		VX5->(DbGoTop())

		If (VX5->(DbSeek(xFilial("VX5")+"Z08"+(cAliasTMP)->VX5_CODIGO))) // Z08 = Acréscimo
			If (RecLock(cAliasTMP, .F.))
            (cAliasTMP)->PACRESC := VX5->VX5_DESCRI
				(cAliasTMP)->(MsUnlock())
			EndIf
      Else
			If (RecLock(cAliasTMP, .T.))
				(cAliasTMP)->PACRESC := "0"
				(cAliasTMP)->(MsUnlock())
			EndIf
      ENDIF
		//DBSelectArea(cAliasTMP)
      (cAliasTMP)->(DBSkip())
   EndDo

   //Verificar Acréscimo e Decréscimo
   (cAliasTMP)->(DbGoTop())
 
   While !(cAliasTMP)->(Eof())
      //Add Temporary Table
		//DbSelectArea("VX5")
		VX5->(DbSetOrder(1))
		VX5->(DbGoTop())

		If (VX5->(DbSeek(xFilial("VX5")+"Z09"+(cAliasTMP)->VX5_CODIGO))) // Z09 = Decréscimo
			If (RecLock(cAliasTMP, .F.))
            (cAliasTMP)->PDECRES := VX5->VX5_DESCRI
				(cAliasTMP)->(MsUnlock())
			EndIf
      Else
			If (RecLock(cAliasTMP, .T.))
				(cAliasTMP)->PDECRES := "0"
				(cAliasTMP)->(MsUnlock())
			EndIf
      ENDIF
      //Verificar valor mínimo de Picking
      //cMotivo := Alltrim((cAliasTMP)->VX5_CODIGO)
      //SX5->(MsSeek(FWxFilial("SX5") + 'ZL' + cMotivo))
      //_nVLMINF := Alltrim(SX5->X5_DESCRI)
      //If (RecLock(cAliasTMP, .F.))
      //   (cAliasTMP)->VALMIN := Val(_nVLMINF)
      //   (cAliasTMP)->(MsUnlock())
      //EndIf

		//DBSelectArea(cAliasTMP)
      (cAliasTMP)->(DBSkip())
   EndDo



   //DBSelectArea(cAliasTMP)
   (cAliasTMP)->(DbGoBottom())

   nUlt = val((cAliasTMP)->VX5_CODIGO) + 1

    //Monta Browse
   (cAliasTMP)->(DbGoTop())
 
   oBrowse:SetAlias(cAliasTMP) //Temporary Table Alias
   oBrowse:SetTemporary(.T.)   //Using Temporary Table
   oBrowse:SetUseFilter(.T.)   //Using Filter
   oBrowse:OptionReport(.F.)   //Disable Report Print
	oBrowse:SetCanSaveArea(.T.) //abertura de mais de uma  browse
	oBrowse:SetMenuDef('')
   oBrowse:SetIgnoreARotina(.T.) // Indica que a mbrowse, ira ignorar a variavel private aRotina na construção das opções de menu.
   oBrowse:SetWalkThru(.F.)
   oBrowse:DisableConfig() // Desabilita a utilização do Browse
   oBrowse:SetAmbiente(.F.) //Habilita a utilização da funcionalidade Ambiente no Browse
   oBrowse:SetFixedBrowse(.T.)
	oBrowse:DisableDetails()

   //oBrowse:SetColumns({oColumn})
   //oBrowse:SetColumns(aBrow)
   //oBrowse:SetFieldFilter(aFilter) //Set Filters

	//oBrowse:SetMenuDef("ZPECF042")

	oBrowse:SetDescription("Tela de Administração de Tipos de Pedidos")

	oBrowse:AddButton("Inclui"		        , {||ZPECF42A(1,nUlt)})
	oBrowse:AddButton("Altera"            , {||ZPECF42A(2,nUlt)})
	oBrowse:AddButton("Visualiza"         , {||ZPECF42A(3,nUlt)})
	oBrowse:AddButton("Exclui"            , {||ZPECF42A(4,nUlt)})
	oBrowse:SetProfileID( '1' )

   oBrowse:Activate(/*oDlg*/) //Caso deseje incluir em um componente de Tela (Dialog, Panel, etc), informar como parâmetro o objeto

   //Delete Temporary Table
   oTempTable:Delete()

   VX5->(DbCloseArea())
 
Return 


//-------------------------------------------------------------------
// Montar o menu Funcional
//-------------------------------------------------------------------
/*Static Function MenuDef()
Local _aRotina := {}
Begin Sequence
	ADD OPTION _aRotina TITLE "Inclui" 				ACTION "ZPECF42A(1,nUlt)" 				OPERATION 3 ACCESS 0
	ADD OPTION _aRotina TITLE "Altera"    			ACTION "ZPECF42A(2,nUlt)" 				OPERATION 4 ACCESS 0
	ADD OPTION _aRotina TITLE "Visualiza"    		ACTION "ZPECF42A(3,nUlt)" 				OPERATION 1 ACCESS 0   
	ADD OPTION _aRotina TITLE "Exclui"    			ACTION "ZPECF42A(4,nUlt)" 				OPERATION 5 ACCESS 0
End Sequence	
Return _aRotina*/

/*/{Protheus.doc} ZPECF42A
@type  Function
@author 
@since 
@version version
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example
@see (links_or_references)
/*/
Static Function ZPECF42A(_nOpcx, _nUlt)
Local _bXTPIMPGWhen 
Local _oCourierNw	 := TFont():New("Courier New",,20,,.F.,,,,.F.,.F.)
Local _nLin        := 13
Local lRet	       := .T.
Local _nTentativas := 1
Local _lControla   := .F.
Local cOpc         := ""

Private aCombo    := {"VENDA","REMESSA","VENDA/USO","USO INTERNO","REFUGO","TRANSF/USO","REM/ARMZ","MUDANCA/FDR"}
Private aCombo1   := Iif(Empty((cAliasTMP)->VS1_XPICKI) , {"Não","Sim"},{"Sim","Não"} )
Private aCombo2   := Iif(AllTrim((cAliasTMP)->AB8_LOCAL)  == "Não" , {"Não","Sim"} ,{"Sim","Não"} )
Private cCodTotvs := Iif(_nOpcx == 1, strzero(_nUlt,3), (cAliasTMP)->VX5_CODIGO)
// pRIVATE cCodTotvs1 := (cAliasTMP)->VX5_CODIGO
Private cDescric  := Iif(_nOpcx == 1, SPACE(40), (cAliasTMP)->VX5_DESCRI)
Private cDescric1 := (cAliasTMP)->VX5_DESCRI
Private cTpVda    := (cAliasTMP)->MH2_TIPO
Private cPriorid  := (cAliasTMP)->CO3_RANK
Private cPriorid1 := Iif (_nOpcx == 1 , SPACE(04), (cAliasTMP)->CO3_RANK)
Private cDePara   := (cAliasTMP)->AA3_STAANT
Private cDePara1  := Iif(_nOpcx == 1 , SPACE(02), (cAliasTMP)->AA3_STAANT)
Private cArm02    := Iif(_nOpcx == 1 , SPACE(04), (cAliasTMP)->AB8_LOCAL) //(cAliasTMP)->AB8_LOCAL
Private cAgrupa   := (cAliasTMP)->VS1_XPICKI
Private nAcres    := (cAliasTMP)->PACRESC
Private nDecres   := (cAliasTMP)->PDECRES 
//Incluido pois esta voltarndo o que esta na variavel e não no banco  DAC 20/10/2026 GAP 7
Private _nVLMINF   := (cAliasTMP)->VALMIN 


_nDesSeg   := nDecres 
_nAcrsEmer := nAcres 

Begin Sequence

	_bXTPIMPGWhen := { || _nOpcx == 1 .Or. _nOpcx == 2  }
    bOK    := {|| nBTOP  := 1,IF(FVAL("bOK"),_oDlg:END(),nBTOP = 0)}
    bSair  := {|| nBTOP  := 0,_oDlg:END()}

    //if AllTrim((cAliasTMP)->VS1_XPICKI) = "Não" .and. _nOpcx <> 1
   If _nOpcx <> 3 
      if !LockByName(_cChave + cFilAnt + "_lock",.T.,.T.)
   		_lControla := .F.
   		For _nTentativas := 1 To 10
   			MsAguarde({|| Sleep(3000) }, "Geração da Onda. Aguarde... ", "Onda sendo Gerada em por outro usuario.")	
   			If LockByName(_cChave + cFilAnt + "_lock",.T.,.T.)
   				_lControla := .T.
   				Exit
   			EndIf
        Next _nTentativas
   
        If !_lControla 
   			MsgInfo("Não foi possivel realizar a Manutenção do Tipo de Pedido. Inicie o processo novamente! Geração da Onda está em uso por outro usuário.","Atenção") 
   			Break
   	   EndIf
      EndIf

      If !LockByName(_cChave008 + cFilAnt + "_lock",.T.,.T.,.T.)
         _lControla := .T.
         MsgInfo("Não é possivel realizar a Manutenção do Tipo de Pedido. " + CRLF + " Geração da Onda está em uso por outro usuário.","Atenção") 
   		Break
      Else
        UnlockByName( _cChave008 + cFilAnt + "_lock" , .T., .T. ) 
   	EndIf
   
   EndIf

   Do Case
      
      Case _nOpcx == 1
         cOpc := "Inclui"
      Case _nOpcx == 2
         cOpc := "Altera"
      Case _nOpcx == 3
         cOpc := "Visualiza"
      Case _nOpcx == 4
         cOpc := "Exclui"

   EndCase

   DEFINE MSDIALOG _oDlg TITLE ""+cOpc+"   |   Tipo de Pedido   |   " + alltrim((cAliasTMP)->VX5_CODIGO) + " - "  +  (cAliasTMP)->VX5_DESCRI   FROM 120,120 TO 500,500 OF oMainWnd PIXEL  //FONT _oCourierNw

	   @ _nLin, 13 SAY 'Código Totvs:' PIXEL Of _oDlg  PIXEL //FONT _oCourierNw
      //If _nOpcx == 1 //.or. _nOpcx == 2
      //   @ _nLin, 130 MSGET cCodTotvs  WHEN .T. SIZE 75, 08 VALID ZFormatCod(cCodTotvs) pixel   Of _oDlg PIXEL FONT _oCourierNw
      //Else
	    @ _nLin, 100 SAY oDesFP VAr cCodTotvs SIZE 75, 08 pixel   Of _oDlg PIXEL //FONT _oCourierNw
      //Endif
	   _nLin += 15

	   @ _nLin, 13 SAY 'Descrição:' PIXEL Of _oDlg  PIXEL //FONT _oCourierNw
      IF _nOpcx == 1 .or. _nOpcx == 2
         @ _nLin, 100 MSGET cDescric picture "@!" WHEN .T. SIZE 75, 08 pixel   Of _oDlg PIXEL FONT _oCourierNw
      Else
	      @ _nLin, 100 SAY oDesFP VAr cDescric1 SIZE 75, 08 pixel   Of _oDlg PIXEL FONT _oCourierNw
      Endif

	   _nLin += 15
	   @ _nLin, 13 SAY 'Tipo de Venda:' PIXEL Of _oDlg  PIXEL //FONT _oCourierNw

      IF _nOpcx == 1 .or. _nOpcx == 2
	      @ _nLin, 100 MsComboBOX oCombo Var cTpVda ITEMS aCombo VALID !Empty(cTpVda) SIZE 75, 08 Of _oDlg PIXEL //FONT _oCourierNw
      Else
         @ _nLin, 100 SAY oDesFP VAr cTpVda SIZE 75, 08  pixel Of _oDlg PIXEL //FONT _oCourierNw
      ENDIF

	   _nLin += 15
	   @ _nLin, 13 SAY 'Agrupa Picking:' PIXEL  Of _oDlg  PIXEL //FONT _oCourierNw
      
      IF _nOpcx == 1 .or. _nOpcx == 2
	      @ _nLin, 100 MsComboBOX oCombo1 Var cAgrupa ITEMS aCombo1 VALID !Empty(cAgrupa) SIZE 75, 08 Of _oDlg PIXEL //FONT _oCourierNw
      Else
	      @ _nLin, 100 SAY oDesFP VAr cAgrupa SIZE 75, 08  pixel Of _oDlg PIXEL //FONT _oCourierNw
      Endif

	   _nLin += 15
	   @ _nLin, 13 SAY 'Rank Prioridade:' PIXEL Of _oDlg  PIXEL //FONT _oCourierNw
      
      IF _nOpcx == 1 .or. _nOpcx == 2
         @ _nLin, 100 MSGET cPriorid1 WHEN .T. SIZE 75, 08 pixel   Of _oDlg PIXEL //FONT _oCourierNw
      Else
	      @ _nLin, 100 SAY oDesFP VAr cPriorid SIZE 75, 08 pixel   Of _oDlg PIXEL //FONT _oCourierNw
      Endif

	   _nLin += 15
	   @ _nLin, 13 SAY 'Consulta Armazem 02:' PIXEL  Of _oDlg  PIXEL //FONT _oCourierNw
      
      IF _nOpcx == 1 .or. _nOpcx == 2
	      @ _nLin, 100 MsComboBOX oCombo2 Var cArm02 ITEMS aCombo2 VALID !Empty(cArm02) SIZE 75, 08 Of _oDlg PIXEL //FONT _oCourierNw
      Else
         @ _nLin, 100 SAY oDesFP VAr cArm02 SIZE 75, 08   pixel of _oDlg PIXEL //FONT _oCourierNw
      Endif

	   _nLin += 15
	   @ _nLin, 13 SAY 'DE-PARA da RGLOG:' PIXEL Of _oDlg  PIXEL //FONT _oCourierNw
      IF _nOpcx == 1 .or. _nOpcx == 2
         @ _nLin, 100 MSGET cDePara1 picture "!!" WHEN .T. SIZE 75, 08 pixel   Of _oDlg PIXEL //FONT _oCourierNw
      Else
       	@ _nLin, 100 SAY oDesFP VAr cDePara SIZE 75, 08  Of pixel of _oDlg PIXEL //FONT _oCourierNw
      Endif

	   _nLin += 15
	   @ _nLin, 13 SAY '% - Acrescimo:' PIXEL Of _oDlg  PIXEL //FONT _oCourierNw
      IF _nOpcx == 1 .or. _nOpcx == 2
         @ _nLin, 100 MSGET _nAcrsEmer picture "999" WHEN .T. SIZE 75, 08 pixel   Of _oDlg PIXEL //FONT _oCourierNw
      Else
       	@ _nLin, 100 SAY oDesFP VAr _nAcrsEmer SIZE 75, 08  Of pixel of _oDlg PIXEL //FONT _oCourierNw
      Endif

	   _nLin += 15
	   @ _nLin, 13 SAY '% - Desconto:' PIXEL Of _oDlg  PIXEL //FONT _oCourierNw
      IF _nOpcx == 1 .or. _nOpcx == 2
         @ _nLin, 100 MSGET _nDesSeg picture "999" WHEN .T. SIZE 75, 08 pixel   Of _oDlg PIXEL //FONT _oCourierNw
      Else
       	@ _nLin, 100 SAY oDesFP VAr _nDesSeg SIZE 75, 08  Of pixel of _oDlg PIXEL //FONT _oCourierNw
      Endif

	   _nLin += 15
	   @ _nLin, 13 SAY 'Val.Minimo (Geral):' PIXEL Of _oDlg  PIXEL //FONT _oCourierNw
      IF _nOpcx == 1 .or. _nOpcx == 2
         @ _nLin, 100 MSGET _nVLMINF picture "@E 999,999" WHEN .T. SIZE 75, 08 pixel   Of _oDlg PIXEL //FONT _oCourierNw
      Else
       	@ _nLin, 100 SAY oDesFP VAr _nVLMINF picture "@E 999,999" SIZE 75, 08  Of pixel of _oDlg PIXEL //FONT _oCourierNw
      Endif

      _nLin += 25
      if  _nOpcx = 4
	      @ _nLin, 100 BMPBUTTON TYPE 1 ACTION (ZPECF042D(),_oDlg:End()) OBJECT oButtOK
      elseif _nOpcx = 3
         @ _nLin, 100 BMPBUTTON TYPE 1 ACTION _oDlg:End() OBJECT oButtOK  
      elseif  _nOpcx = 1 
         @ _nLin, 100 BMPBUTTON TYPE 1 ACTION (ZPECF042I(),_oDlg:End()  ) OBJECT oButtOK
      elseif _nOpcx == 2
         @ _nLin, 100 BMPBUTTON TYPE 1 ACTION (ZPECF042A(),_oDlg:End()  ) OBJECT oButtOK
      endif
      
      @ _nLin,147 BMPBUTTON TYPE 2 ACTION _oDlg:End() OBJECT oButtCc
     
   ACTIVATE DIALOG _oDlg CENTERED

   nDecres := _nDesSeg    
   nAcres  := _nAcrsEmer 

End Sequence

If _nOpcx <> 3 
   UnlockByName( _cChave + cFilAnt + "_lock" , .T., .T. ) 
EndIf

Return(lRet)

/*/{Protheus.doc} ZPECF042D

@type  Function
@author 
@since 
@version version
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example
@see (links_or_references)
/*/
Static Function ZPECF042D()
Local lRet := .F.
Local cQuery := ""

   cAliasExis := GetNextAlias()

   //Busca os tipos de pedidos na VX5
   cQuery := "SELECT VS1.VS1_NUMORC "
   cQuery += "FROM " + RetSqlName("VS1") + " VS1 "
   cQuery += "WHERE VS1.VS1_FILIAL = '" + FWxFILIAL("VS1") + "' "
   cQuery += "  AND VS1.D_E_L_E_T_ = ' ' AND VS1.VS1_XTPPED = '" + Alltrim((cAliasTMP)->VX5_CODIGO) + "'"
    
   cQuery := ChangeQuery(cQuery)
 
   PlsQuery(cQuery, cAliasExis )
 
   nOrder := 01

   (cAliasExis)->(DbGoTop())

   If (cAliasExis)->(Eof())

      If MsgYesNo( "Confirma a Exclusão do Tipo de Pedido: " + Alltrim((cAliasTMP)->VX5_CODIGO) + "  -  " + Alltrim((cAliasTMP)->VX5_DESCRI) +" ? " )

         lRet := .T.
         If (RecLock("Z07", .T.)) 
            Z07->Z07_DATA   := date()
            Z07->Z07_OPERA  := "DELETOU"
            Z07->Z07_USER   := RetCodUsr()
            Z07->Z07_CODTOT := (cAliasTMP)->VX5_CODIGO
            Z07->Z07_DESCA  := (cAliasTMP)->VX5_DESCRI
            Z07->Z07_DESCD  := (cAliasTMP)->VX5_DESCRI
            Z07->Z07_TPVDA  := (cAliasTMP)->MH2_TIPO   
            Z07->Z07_TPVDD  := (cAliasTMP)->MH2_TIPO   
            Z07->Z07_AGRA   := (cAliasTMP)->VS1_XPICKI  
            Z07->Z07_AGRD   := (cAliasTMP)->VS1_XPICKI  
            Z07->Z07_RGLOGA := (cAliasTMP)->AA3_STAANT 
            Z07->Z07_RGLOGD := (cAliasTMP)->AA3_STAANT 
            Z07->Z07_ARMA   := (cAliasTMP)->AB8_LOCAL  
            Z07->Z07_ARMD   := (cAliasTMP)->AB8_LOCAL  
            Z07->Z07_RANKA  := (cAliasTMP)->CO3_RANK   
            Z07->Z07_RANKD  := (cAliasTMP)->CO3_RANK  
            Z07->Z07_PACREA := (cAliasTMP)->PACRESC  
            Z07->Z07_PACRED := (cAliasTMP)->PACRESC 
            Z07->Z07_PACREA := (cAliasTMP)->PDECRES  
            Z07->Z07_PACRED := (cAliasTMP)->PDECRES
            Z07->Z07_VALMIN := (cAliasTMP)->VALMIN    
            Z07->(MsUnlock())
         EndIf

         If (VX5->(DbSeek(xFilial("VX5")+"Z00"+(cAliasTMP)->VX5_CODIGO)))
            If (RecLock("VX5", .F.))
               VX5->(DbDelete())
               VX5->(MsUnlock())
            EndIf
         Endif
         If (VX5->(DbSeek(xFilial("VX5")+"Z02"+(cAliasTMP)->VX5_CODIGO)))
            If (RecLock("VX5", .F.))
               VX5->(DbDelete())
               VX5->(MsUnlock())
            EndIf
         Endif
         If (VX5->(DbSeek(xFilial("VX5")+"Z03"+(cAliasTMP)->VX5_CODIGO)))
            If (RecLock("VX5", .F.))
               VX5->(DbDelete())
               VX5->(MsUnlock())
            EndIf
         Endif
         If (VX5->(DbSeek(xFilial("VX5")+"Z04"+(cAliasTMP)->VX5_CODIGO)))
            If (RecLock("VX5", .F.))
               VX5->(DbDelete())
               VX5->(MsUnlock())
             EndIf
         Endif
         If (VX5->(DbSeek(xFilial("VX5")+"Z06"+(cAliasTMP)->VX5_CODIGO)))
            If (RecLock("VX5", .F.))
               VX5->(DbDelete())
               VX5->(MsUnlock())
            EndIf
         Endif
         If (VX5->(DbSeek(xFilial("VX5")+"Z07"+(cAliasTMP)->VX5_CODIGO)))
            If (RecLock("VX5", .F.))
               VX5->(DbDelete())
               VX5->(MsUnlock())
            EndIf
         Endif
         If (VX5->(DbSeek(xFilial("VX5")+"Z08"+(cAliasTMP)->VX5_CODIGO)))
            If (RecLock("VX5", .F.))
               VX5->(DbDelete())
               VX5->(MsUnlock())
            EndIf
         Endif
         If (VX5->(DbSeek(xFilial("VX5")+"Z09"+(cAliasTMP)->VX5_CODIGO)))
            If (RecLock("VX5", .F.))
               VX5->(DbDelete())
               VX5->(MsUnlock())
            EndIf
         Endif
         If (RecLock(cAliasTMP, .F.))
            (cAliasTMP)->(DbDelete())
            (cAliasTMP)->(MsUnlock())
         EndIf
         MsgInfo("Tipo de Pedido excluido com sucesso!")

         (cAliasTMP)->(DbGoTop())         
         oBrowse:Refresh()    
               
      Endif    
   Else
      MsgInfo("Tipo de Pedido não pode ser excluido, Existe movimento com esse tipo de pedido!")
   Endif

Return(lRet)

/*/{Protheus.doc} ZPECF042I

@type  Function
@author 
@since 
@version version
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example
@see (links_or_references)
/*/
Static Function ZPECF042I()
Local lRet := .T.

	if MsgYesNo( "Confirma a Inclusão do Tipo de Pedido?" )
    
      if empty(cCodTotvs)
         MsgInfo("Código Totvs não pode ser em branco!")
         lRet := .F.
      Endif

      If (VX5->(DbSeek(xFilial("VX5")+"Z00"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         MsgInfo("Tipo de Pedido Já cadastrado!")
         lRet := .F.
      Endif

      If empty(cDescric)
         MsgInfo("Descrição não pode ser em branco!")
         lRet := .F.
      Endif

      If empty(cPriorid1)
         MsgInfo("Rank de Prioridade não pode ser em branco!")
         lRet := .F.
      Endif

      If empty(cDePara1)
         MsgInfo("DePara RGLOG não pode ser em branco!")
         lRet := .F.
      Endif

      If (VX5->(DbSeek(xFilial("VX5")+"Z03"+cPriorid1))) .and. lRet 
         //GAP720 | Tela de Pedido Peças - DAC 20/10/2026
         //Permitir incluir com prioridade igual
         //MsgInfo("Rank de Prioridade do Picking, já utilizado!")
         //lRet := .F.
         If !FWAlertYesNo("Rank "+cPriorid1+" de Prioridade do Picking já utilizado, Confirma o Ranking ?", "Confirma?")
            lRet := .F.
         Endif 
      Endif

      If Len(alltrim(cPriorid1)) < 3 .and. lRet 
         MsgInfo("Rank de Prioridade do Picking deve conter 3 carateres !")
         lRet := .F.
      Endif
       
      If (VX5->(DbSeek(xFilial("VX5")+"Z00"))) .and. lRet //.and. _nOpcx = 1
         while VX5->VX5_CHAVE = "Z00"
            IF ALLTRIM(VX5->VX5_DESCRI) = ALLTRIM(cDescric)
               MsgInfo("Descrição já em uso!")
               lRet := .F.
            ENDIF
            VX5->(DBSkip())
         EndDo
      Endif
       
      If lRet 
        //      
         If (RecLock("VX5", .T.))
            VX5->VX5_FILIAL := FwXFilial("VX5")
            VX5->VX5_CHAVE  := "Z00"
            VX5->VX5_CODIGO := cCodTotvs
            VX5->VX5_DESCRI := cDescric
            VX5->(MsUnlock())
         EndIf

      Endif   

      If !(VX5->(DbSeek(xFilial("VX5")+"Z02"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         If (RecLock("VX5", .T.))
            VX5->VX5_FILIAL := FwXFilial("VX5")
            VX5->VX5_CHAVE  := "Z02"
            VX5->VX5_CODIGO := cCodTotvs
			   VX5->VX5_DESCRI := cTpVda
            VX5->(MsUnlock())
         EndIf
      Endif

      If !(VX5->(DbSeek(xFilial("VX5")+"Z03"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         If (RecLock("VX5", .T.))
            VX5->VX5_FILIAL := FwXFilial("VX5")
            VX5->VX5_CHAVE  := "Z03"
            VX5->VX5_CODIGO := cCodTotvs
			   VX5->VX5_DESCRI := cPriorid1
         EndIf
      Endif

      If !(VX5->(DbSeek(xFilial("VX5")+"Z04"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         If (RecLock("VX5", .T.))
            VX5->VX5_FILIAL := FwXFilial("VX5")
            VX5->VX5_CHAVE  := "Z04"
            VX5->VX5_CODIGO := cCodTotvs
			   VX5->VX5_DESCRI := cDePara1
         EndIf
      Endif
       
      If !(VX5->(DbSeek(xFilial("VX5")+"Z06"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         If (RecLock("VX5", .T.))
            VX5->VX5_FILIAL := FwXFilial("VX5")
            VX5->VX5_CHAVE  := "Z06"
            VX5->VX5_CODIGO := cCodTotvs
  			   VX5->VX5_DESCRI := Iif( cArm02 = "Sim", "02", "")
         EndIf
      Endif

      If !(VX5->(DbSeek(xFilial("VX5")+"Z07"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         If (RecLock("VX5", .T.))
            VX5->VX5_FILIAL := FwXFilial("VX5")
            VX5->VX5_CHAVE  := "Z07"
            VX5->VX5_CODIGO := cCodTotvs
			   VX5->VX5_DESCRI := cDescric
         EndIf
      Endif

      If !(VX5->(DbSeek(xFilial("VX5")+"Z08"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         If (RecLock("VX5", .T.))
            VX5->VX5_FILIAL := FwXFilial("VX5")
            VX5->VX5_CHAVE  := "Z08"
            VX5->VX5_CODIGO := cCodTotvs
			   VX5->VX5_DESCRI := _nAcrsEmer
         EndIf
      Endif
    
      If !(VX5->(DbSeek(xFilial("VX5")+"Z09"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         If (RecLock("VX5", .T.))
            VX5->VX5_FILIAL := FwXFilial("VX5")
            VX5->VX5_CHAVE  := "Z09"
            VX5->VX5_CODIGO := cCodTotvs
			   VX5->VX5_DESCRI := _nDesSeg
         EndIf
      Endif

      If lRet 

      //aadd(aParametro, {"CMV_PEC012",;
      //                  "N",;
      //                  "I percentual a ser aplicado no produto do seguro",;
      //                  _nAcrsEmer;   
      //                  })
      //u_zAltPar(aParametros)

      //aadd(aParametro, {"CMV_PEC013",;
      //                  "N",;
      //                  "percentual a ser aplicado no produto da garantia",;
      //                  _nDesSeg;
      //                  })
      //u_zAltPar(aParametros)

         If (RecLock("Z07", .T.)) 
            Z07->Z07_DATA   := date()
            Z07->Z07_OPERA  := "INCLUIU"
            Z07->Z07_USER   := RetCodUsr()
            Z07->Z07_CODTOT := cCodTotvs
            Z07->Z07_DESCA  := cDescric
            Z07->Z07_DESCD  := cDescric
            Z07->Z07_TPVDA  := cTpVda
            Z07->Z07_TPVDD  := cTpVda
            Z07->Z07_AGRA   := cAgrupa 
            Z07->Z07_AGRD   := cAgrupa 
            Z07->Z07_RGLOGA := cDePara1 
            Z07->Z07_RGLOGD := cDePara1 
            Z07->Z07_ARMA   := cArm02
            Z07->Z07_ARMD   := cArm02
            Z07->Z07_RANKA  := cPriorid1  
            Z07->Z07_RANKD  := cPriorid1
            Z07->Z07_PACREA := VAL(_cPacrea) 
            Z07->Z07_PACRED := VAL(nAcres) 
            Z07->Z07_PEDCAN := VAL(_cPdecan) 
            Z07->Z07_DECDEP := VAL(nDecres) 
            Z07->Z07_VALMIN := _nVLMINF              
            Z07->(MsUnlock())
         EndIf
         
         If (RecLock(cAliasTMP, .T.)) 
            (cAliasTMP)->VX5_CODIGO := cCodTotvs 
            (cAliasTMP)->VX5_DESCRI := cDescric
            (cAliasTMP)->MH2_TIPO   := cTpVda
            (cAliasTMP)->CO3_RANK   := cPriorid1
            (cAliasTMP)->AA3_STAANT := cDePara1
            (cAliasTMP)->AB8_LOCAL  := cArm02
            (cAliasTMP)->VS1_XPICKI := cAgrupa
            (cAliasTMP)->PACRESC    := nAcres
            (cAliasTMP)->PDECRES    := nDecres  
    	      (cAliasTMP)->VALMIN     := _nVLMINF                
            (cAliasTMP)->(MsUnlock())
         EndIf

         //Salvar conteúdo de parâmetro na SX5
         cMotivo := cCodTotvs 
         cConteud:= _nVLMINF
         zAltPar(cMotivo,cConteud)         

         MsgInfo("Tipo de Pedido cadastrado com sucesso!")
     
         oBrowse:Refresh()
         (cAliasTMP)->(DbGoBottom()) 

      Endif
   Endif    

Return(lRet)

/*/{Protheus.doc} ZPECF042A

@type  Function Alteração
@author 
@since 
@version version
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example
@see (links_or_references)
/*/
Static Function ZPECF042A()
Local lRet := .T.
Local _cDescric 
Local _cTpVda
Local _cAgrupa 
Local _cDePara1 
Local _cArm02
Local _cPriorid1 
//Local _cPacrea
//Local _cPdecan 

	if MsgYesNo( "Confirma a Alteração do Tipo de Pedido?" )
    
      If empty(cDescric)
         MsgInfo("Descrição não pode ser em branco!")
         lRet := .F.
      Endif

      If empty(cAgrupa)
         MsgInfo("Agrupa Picking não pode ser em branco!")
         lRet := .F.
      Endif

      If empty(cPriorid1)
         MsgInfo("Rank de Prioridade não pode ser em branco!")
         lRet := .F.
      Endif

      If empty(cDePara1)
         MsgInfo("DePara RGLOG não pode ser em branco!")
         lRet := .F.
      Endif

      If (VX5->(DbSeek(xFilial("VX5")+"Z03"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         IF ALLTRIM(VX5->VX5_DESCRI) <> ALLTRIM(cPriorid1)
            VX5->(DbGoTop())
            VX5->(DbSeek(xFilial("VX5")+"Z03"))
            while VX5->VX5_CHAVE = "Z03"
               IF ALLTRIM(VX5->VX5_DESCRI) = ALLTRIM(cPriorid1) .And. lRet
                  //GAP720 | Tela de Pedido Peças - DAC 20/10/2026
                  //Permitir Alterar com prioridade igual
                  // MsgInfo("Código do Rank ee Prioridade já em uso!")
                  // lRet := .F.
                  If !FWAlertYesNo("Rank "+cPriorid1+" de Prioridade do Picking já utilizado, Confirma alteração Ranking ?", "Confirma?")
                     lRet := .F.
                     Exit
                  Endif 
               ENDIF
               VX5->(DBSkip())
            EndDo
         Endif
      Endif

      If Len(alltrim(cPriorid1)) < 3 .and. lRet 
         MsgInfo("Rank de Prioridade do Picking deve conter 3 carateres !")
         lRet := .F.
      Endif

       /*
       If (VX5->(DbSeek(xFilial("VX5")+"Z04"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
            IF ALLTRIM(VX5->VX5_DESCRI) <> ALLTRIM(cDePara1)
               VX5->(DbGoTop())
               VX5->(DbSeek(xFilial("VX5")+"Z04"))
               while VX5->VX5_CHAVE = "Z04"
                  IF ALLTRIM(VX5->VX5_DESCRI) = ALLTRIM(cDePara1)
                     MsgInfo("Código de integração RGLOG já em uso!")
                    lRet := .F.
                  ENDIF
                  VX5->(DBSkip())
                END
            Endif
       Endif
       */
    
      If (VX5->(DbSeek(xFilial("VX5")+"Z04"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         IF SUBSTR(VX5->VX5_DESCRI,1,2) <> SUBSTR(cDePara1,1,2)
            _cDePara1 := VX5->VX5_DESCRI 
            If (RecLock("VX5", .F.))
               VX5->VX5_DESCRI := cDePara1
               VX5->(MsUnlock())
            EndIf
         Else
            _cDePara1 := cDePara1
         Endif
      Endif

      If (VX5->(DbSeek(xFilial("VX5")+"Z00"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         IF ALLTRIM(VX5->VX5_DESCRI) <> ALLTRIM(cDescric)
            If VX5->(DbSeek(xFilial("VX5")+"Z00"))
               While VX5->VX5_CHAVE = "Z00"
                  If ALLTRIM(VX5->VX5_DESCRI) = ALLTRIM(cDescric)
                     MsgInfo("Descrição já em uso!")
                     lRet := .F.
                  Endif   
                  VX5->(DBSkip())
               Enddo
            Endif
         Endif       
      Endif
   
      If (VX5->(DbSeek(xFilial("VX5")+"Z00"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         _cDescric := VX5->VX5_DESCRI
         If (RecLock("VX5", .F.))
		      VX5->VX5_DESCRI := cDescric
            VX5->(MsUnlock())
         EndIf
         
         If (VX5->(DbSeek(xFilial("VX5")+"Z07"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
            If (RecLock("VX5", .F.))
 			      VX5->VX5_DESCRI := cDescric  
               VX5->(MsUnlock())
            EndIf
         ENDIF       
      Endif

      If (VX5->(DbSeek(xFilial("VX5")+"Z02"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         _cTpVda := VX5->VX5_DESCRI
         If (RecLock("VX5", .F.))
      		VX5->VX5_DESCRI := cTpVda
            VX5->(MsUnlock())
         EndIf
      Endif

      If (VX5->(DbSeek(xFilial("VX5")+"Z03"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         _cPriorid1 := VX5->VX5_DESCRI
         If (RecLock("VX5", .F.))
			   VX5->VX5_DESCRI := cPriorid1
            VX5->(MsUnlock())
          EndIf
      Endif
      
      IF cArm02 == "Sim"
         If !(VX5->(DbSeek(xFilial("VX5")+"Z06"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
            _cArm02 := "Não"
            If (RecLock("VX5", .T.))
               VX5->VX5_FILIAL := FwXFilial("VX5")
               VX5->VX5_CHAVE := "Z06"
               VX5->VX5_CODIGO := cCodTotvs
               VX5->VX5_DESCRI := "02"
               VX5->(MsUnlock())
            EndIf
         Else
            _cArm02 := "Sim"
         Endif   
      
      ElseIf cArm02 == "Não"
         
         If (VX5->(DbSeek(xFilial("VX5")+"Z06"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
            _cArm02 := "Sim"
            If (RecLock("VX5", .F.))
               VX5->(DbDelete())
               VX5->(MsUnlock())
            EndIf
         Else
            _cArm02 := "Não"
         Endif
      Endif

      If cAgrupa = "Sim"
         If !(VX5->(DbSeek(xFilial("VX5")+"Z07"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
            _cAgrupa := "Não"
            If (RecLock("VX5", .T.))
               VX5->VX5_FILIAL := FwXFilial("VX5")            
               VX5->VX5_CHAVE  := "Z07"
               VX5->VX5_CODIGO := cCodTotvs
		         VX5->VX5_DESCRI := cDescric
               VX5->(MsUnlock())
            EndIf
         ELSE
            _cAgrupa := "Sim"
         Endif  
      ElseIf cAgrupa = "Não"   
         If (VX5->(DbSeek(xFilial("VX5")+"Z07"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
            //_cAgrupa :=  "Sim"       //Estava SIM mas gravava trocado tem que ser não
            If (RecLock("VX5", .F.))
               VX5->(DbDelete())
               VX5->(MsUnlock())
            EndIf
         Else
            _cAgrupa := "Não"
         Endif  
      Endif
   
      If (VX5->(DbSeek(xFilial("VX5")+"Z08"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         If (RecLock("VX5", .F.))
            //VX5->VX5_CHAVE  := "Z08"
            //VX5->VX5_CODIGO := cCodTotvs
            VX5->VX5_DESCRI := _nAcrsEmer
            VX5->(MsUnlock())
         EndIf
      Endif  
   
      If (VX5->(DbSeek(xFilial("VX5")+"Z09"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         If (RecLock("VX5", .F.))
            //VX5->VX5_CHAVE  := "Z09"
            //VX5->VX5_CODIGO := cCodTotvs
            VX5->VX5_DESCRI := _nDesSeg
            VX5->(MsUnlock())
         EndIf
      Endif 
   
     VX5->(DbCloseArea())
     // aadd(aParametro, {"CMV_PEC012",;
     //                   "N",;
     //                   "A percentual a ser aplicado no produto do seguro",;
     //                   _nDesSeg;  
     //                   })
     // u_zAltPar(aParametros)

     // aadd(aParametro, {"CMV_PEC013",;
     //                   "N",;
     //                   "percentual a ser aplicado no produto da garantia",;
     //                   _nAcrsEmer;
     //                   })
     // u_zAltPar(aParametros)

      If lRet 
         If (RecLock("Z07", .T.)) 
            Z07->Z07_DATA   := date()
            Z07->Z07_OPERA  := "ALTEROU"
            Z07->Z07_USER   := RetCodUsr()
            Z07->Z07_CODTOT := cCodTotvs
            Z07->Z07_DESCA  := _cDescric
            Z07->Z07_TPVDA  := _cTpVda
            Z07->Z07_AGRA   := _cAgrupa 
            Z07->Z07_RGLOGA := _cDePara1 
            Z07->Z07_ARMA   := _cArm02
            Z07->Z07_RANKA  := _cPriorid1  
            Z07->Z07_DESCD  := cDescric
            Z07->Z07_TPVDD  := cTpVda
            Z07->Z07_AGRD   := cAgrupa 
            Z07->Z07_RGLOGD := cDePara1 
            Z07->Z07_ARMD   := cArm02
            Z07->Z07_RANKD  := cPriorid1  
            Z07->Z07_PACREA := VAL(_nAcrsEmer)   
            Z07->Z07_PACRED := VAL(_nAcrsEmer)              
            Z07->Z07_PEDCAN := VAL(_nDesSeg)     
            Z07->Z07_DECDEP := VAL(_nDesSeg)  //
    	      Z07->Z07_VALMIN := _nVLMINF 
            Z07->(MsUnlock())
         EndIf

         If (RecLock(cAliasTMP, .F.)) 
            (cAliasTMP)->VX5_DESCRI := cDescric
            (cAliasTMP)->MH2_TIPO   := cTpVda
            (cAliasTMP)->CO3_RANK   := cPriorid1
            (cAliasTMP)->AA3_STAANT := cDePara1
            (cAliasTMP)->AB8_LOCAL  := cArm02
            (cAliasTMP)->VS1_XPICKI := cAgrupa
            (cAliasTMP)->PACRESC    := _nAcrsEmer
            (cAliasTMP)->PDECRES    := _nDesSeg 
            (cAliasTMP)->VALMIN     := _nVLMINF              
            (cAliasTMP)->(MsUnlock())
         EndIf

         //Salvar conteúdo de parâmetro na SX5
         cMotivo := cCodTotvs 
         cConteud:= _nVLMINF
         zAltPar(cMotivo,cConteud)  

         MsgInfo("Tipo de Pedido alterado com sucesso!")

      Endif
   Endif

   oBrowse:Refresh(.T.)

Return(lRet)

Static Function ZFormatCod(cCod)
    cCodTotvs := STRZERO(VAL(cCOD),3)
Return (cCodTotvs)


/*/{Protheus.doc} zAltPar
Função para alteração de parâmetros (SX5)
@type function
@author RABELO
@since 03/06/2025
@version 1.0
    @param aPars, Array, Array com os parâmetros do sistema
    @example
    u_zAltPar(aParametros)         U_zCriaPar(aParametro)     
            aadd(aParametro , {"CMV_PECTGA",;
                            "C",;
                            "Tabela de preço para Garantia",;
                            "";
                            })
    @see https://terminaldeinformacao.com
    @obs Abaixo a estrutura do array:
        [01] - Parâmetro (ex.: "MV_X_TST")
        [02] - Tipo (ex.: "C")
        [03] - Descrição (ex.: "Parâmetro Teste")
        [04] - Conteúdo (ex.: "123;456;789")
/*/
Static Function zAltPar(cMotivo,cConteud)
    Local aArea     := GetArea()

    Local cTextoPor := Alltrim(Str(cConteud))                 // Descrição em Português (X5_DESCRI)
    Local cTextoSpa := Alltrim(Str(cConteud))                 // Descrição em Espanhol (X5_DESCSPA)
    Local cTextoEng := Alltrim(Str(cConteud))                 // Descrição em Inglês (X5_DESCENG)

    If FWPutSX5(,cTabela, Alltrim(cMotivo), cTextoPor, cTextoSpa, cTextoEng)
        //FWAlertSuccess("Item " + cMotivo + " da Tabela " + cTabela + " gravado com sucesso!", "Sucesso")
    Else
        //FWAlertError("Não foi possível gravar o registro na SX5.", "Erro")   //Inibido por aparecer mesmo gravando
    EndIf

   /* Local nAtual    := 0
    Local aArea     := GetArea()
    Local aAreaX5   := SX5->(GetArea())
    //Default aPars   := {}

    DbSelectArea("SX5")
    SX5->(DbSetOrder(1))
    SX5->(DbGoTop())
     
    For nAtual := 1 To Len(aPars)
        If SX5->(DbSeek(xFilial("SX5") + cTabela))         //(DbSeek(cFilant+aPars[nAtual][1]))
            RecLock("SX5",.F.)
               SX5->X5_CONTEUD  := aPars[nAtual][2]
               SX5->X5_CONTSPA  := aPars[nAtual][2]
               SX5->X5_CONTENG  := aPars[nAtual][2]
            SX5->(MsUnlock())
        EndIf
    Next
     
    RestArea(aAreaX5)*/
    
    RestArea(aArea)
Return
