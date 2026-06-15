#include 'protheus.ch'
#include 'parmtype.ch'

/*/{Protheus.doc} EICPO400
	Ponto de Entrada para a Manutenção da PO
	@type  Function
	@author Victor Gisoldi Matos
	@since 15/06/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	@see (links_or_references)
/*/
User Function EICPO400()
/*
Local _nOpc      := 0
Local _lJobStart := .T.
Local _aEmpFil   := {cEmpAnt,cFilAnt}
Local _cFun      := Alltrim(Funname())
Local _cUsuario  := RETCODUSR()
*/
Local _cMotivo 	:= space(255)

Public cMotivo	:= space(255)

Do Case 

	Case ParamIXB == Upper("GRV_WORK_COM_SW1")

		RecLock("WORK",.F.)
		WORK->W3_CORINT := SW1->W1_CORINT
		WORK->W3_COREXT := SW1->W1_COREXT
		WORK->W3_OPCION := SW1->W1_OPCION
		WORK->W3_ANOFAB := SW1->W1_ANOFAB
		WORK->W3_ANOMOD := SW1->W1_ANOMOD
		WORK->(MsUnLock())

	Case ParamIXB == "DEPOIS_GRAVA_INC_PO" 

		If lDepoisGrvIncPO

			If FindFunction("U_ZEICF014") 

				U_ZEICF014()

			Endif

				U_xGRVP400()

			Else 

				MsgInfo("Operação de gravação cancelada!") 

			Endif

	Case ParamIXB == "DEPOIS_ALTERA_INC_PO" 
	
		If FindFunction("U_ZEICF014") 
	
			U_ZEICF014()
	
		Endif

    /*Case ParamIXB == "PO_PesqSI_Sel"
	
		For i:=1 to Len(oPanel:OWND:aControls)
	
			xBtn := oPanel:OWND:aControls[i]
	
			If AllTrim(xBtn:cTitle) == "Busca Item"
	
				xBtn:lActive := .F.
				i := Len(oPanel:OWND:aControls)+1
	
			Endif
	
		Next*/

	Case Paramixb == "BROWSE_VISUALIZAR" 

		If ALTERA = .T. .OR. nOpcaux = 2 
	
			SetKey (VK_F4,{||U_ZEICF020()})
			//SetKey (VK_F4,{||})
	
		EndIf

	Case ParamIXB == "ALTERAR" 

		SetKey (VK_F4,{||U_ZEICF020()})
		//SetKey (VK_F4,{||})

	Case Paramixb == "ANTES_ELIMINA" 
 			 
		SetKey (VK_F4,{||U_ZEICF020()})

	Case Paramixb == "VAL_GRAVA_PO"
			
		If Empty(SW0->W0_XCLAIMP) .OR. Empty(SW0->W0_TIPIMP)
		
			lGravaPO := fTela()
			//lGravaPO := .F.
		
		Else
		
			lGravaPO := .T.
			M->W2_XTIPIMP:= SW0->W0_TIPIMP
			M->W2_XCLAIMP := SW0->W0_XCLAIMP
			
		EndIf
 
    Case ParamIXB == "ANTES_ESTORNO_PO" ///////////////////////////////////////////////////////////////////////////////////// GAP656 - Mudando a chamada do motivo

        MsgInfo("Entrou no ponto de entrada '" + ParamIXB + "'.")
		
		If FindFunction("U_ZCOMF015")

			U_TelMotivo(@_cMotivo) 
			cMotivo := _cMotivo // GAP656 - Mudando a chamada do motivo
			/*_nOpc := If(INCLUI,3, ;
					 IF(ALTERA,4, ;
					 5) )
			StartJob("U_ZCOMF015",GetEnvServer(),.F.,"PC",_nOpc,,,,,_lJobStart,_aEmpFil,_cFun,INCLUI,ALTERA,_cUsuario,_cMotivo )*/

		EndIf

	EndCase

return nil

/*/{Protheus.doc} fTela
	Tela de seleção do Tipo de Importação
	@type  Function
	@author Victor Gisoldi Matos
	@since 15/06/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	@see (links_or_references)
/*/
Static Function fTela()

Local aArea 	:= GetArea()
Local aParamBox := {}
Local aMvPar	:= {}
Local cZZ8   	:= Space(15)
Local cTipo  	:= ""
Local cTexto 	:= "Tipo de Importação não foi salvo corretamente, selecione o Tipo de Importação:"
Local lRet   	:= .T.
Local lOk    	:= .T.
Local nMv    	:= 0

DbSelectArea('ZZ8')
ZZ8->(DbSetOrder(1))

aAdd(aParamBox,{9,cTexto,200,14,.T.})
//aAdd(aParamBox,{9,Space(10),200,14,.T.})
aAdd(aParamBox,{1,"Tipo de Importação",cZZ8,"","","ZZ8","",0,.T.}) 

For nMv := 1 To 40

    aAdd( aMvPar, &( "MV_PAR" + StrZero( nMv, 2, 0 ) ) )

Next nMv

While lOk
	
	If ParamBox(aParamBox, "Atenção")

		lOk := !(ZZ8->(DbSeek(xFilial('ZZ8') + MV_PAR02 )))
		cZZ8  := MV_PAR02
		cTipo := ZZ8->ZZ8_TIPO
		lRet := .T.

		If lOk 

			MSGALERT( "Tipo de Importação não encontrado, verifique!", "Atenção" )

		EndIf 

	Else

		lRet := .F.
		lOk := .F.

	EndIf

EndDo

If lRet 

	M->W2_XTIPIMP:= cZZ8
	M->W2_XCLAIMP := cTipo
	
	RECLOCK( 'SW0', .F. )
	SW0->W0_TIPIMP  := M->W2_XTIPIMP
	SW0->W0_XCLAIMP := M->W2_XCLAIMP
	SW0->(MsUnlock())

EndIf

For nMv := 1 To Len( aMvPar )

    &( "MV_PAR" + StrZero( nMv, 2, 0 ) ) := aMvPar[ nMv ]

Next nMv

RestArea(aArea)

Return lRet
