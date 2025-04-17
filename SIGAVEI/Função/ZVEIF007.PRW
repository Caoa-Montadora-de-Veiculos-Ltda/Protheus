#Include 'Protheus.ch'
#Include 'Topconn.ch'
#Include "TOTVS.CH"

 /*/{Protheus.doc} nomeFunction
(long_description)
@type  Function
@author user
@since 09/04/2025
@version version
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example
(examples)
@see (links_or_references)
    /*/
User Function ZVEIF007(cPedCom)

	Local aAreaSC5	:= SC5->(GetArea())
	Local aAreaSC6	:= SC6->(GetArea())
	Local _aCabec	:= {}
    Local cAliasTRB	:= GetNextAlias()
	Local nErros
    
    cQuery := CRLF + " SELECT SC5.C5_NUM FROM " + RetSQLName('SC5') + " SC5  "
	
    cQuery += CRLF + " 	JOIN " + RetSQLName('SC6') + " SC6  "
	cQuery += CRLF + "         ON  SC5.C5_FILIAL  = SC6.C6_FILIAL  "
	cQuery += CRLF + "         AND SC5.C5_NUM     = SC6.C6_NUM "
	cQuery += CRLF + "         AND SC5.D_E_L_E_T_ = ' ' "
	
    cQuery += CRLF + " 	JOIN  " + RetSQLName('VRJ') + " VRJ  "
	cQuery += CRLF + "    	   ON  VRJ.VRJ_FILIAL  = '" + FWxFilial('VRJ') + "' "
	cQuery += CRLF + "     	   AND VRJ.VRJ_PEDCOM = SC6.C6_PEDCLI "
	cQuery += CRLF + "         AND VRJ.D_E_L_E_T_  <> '*' "
    
    cQuery += CRLF + " 	JOIN " + RetSQLName('VRK') + " VRK    "
    cQuery += CRLF + "         ON  VRK.VRK_FILIAL  = VRJ.VRJ_FILIAL   "
    cQuery += CRLF + "         AND VRK.VRK_PEDIDO  = VRJ.VRJ_PEDIDO "
    cQuery += CRLF + " 	       AND VRK.D_E_L_E_T_  <> '*' "
    

    cQuery += CRLF + " WHERE SC5.C5_FILIAL = '" + FWxFilial('SC5') + "' "
    cQuery += CRLF + "   AND VRJ.VRJ_PEDCOM  = '"+cPedCom+"' "

	cQuery := ChangeQuery(cQuery)

	// Executa a consulta.
	DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasTRB, .T., .T. )

	DbSelectArea((cAliasTRB))
	nTotReg := Contar(cAliasTRB,"!Eof()")
	(cAliasTRB)->(dbGoTop())
	While (cAliasTRB)->(!Eof())

		DbSelectArea("SC5")
		SC5->(DbSetOrder(1))
		If SC5->(DbSeek(xFilial("SC5") + (cAliasTRB)->C5_NUM ))

			aAdd(_aCabec,{"C5_NUM"   	,SC5->C5_NUM  	    ,Nil})
			aAdd(_aCabec,{"C5_TIPO"   	,SC5->C5_TIPO    	,Nil})
			aAdd(_aCabec,{"C5_CLIENTE"	,SC5->C5_CLIENTE	,Nil})
			aAdd(_aCabec,{"C5_LOJACLI"	,SC5->C5_LOJACLI    ,Nil})
			aAdd(_aCabec,{"C5_TIPOCLI"	,SC5->C5_TIPOCLI    ,Nil})
			aAdd(_aCabec,{"C5_CONDPAG"	,SC5->C5_CONDPAG	,Nil})
			aAdd(_aCabec,{"C5_EMISSAO"	,SC5->C5_EMISSAO    ,Nil})
			aAdd(_aCabec,{"C5_TRANSP"	,SC5->C5_TRANSP    	,Nil})
			aAdd(_aCabec,{"C5_TPFRETE"	,SC5->C5_TPFRETE    ,Nil})
			aAdd(_aCabec,{"C5_TABELA"	,SC5->C5_TABELA   	,Nil})

		EndIf

		lMsHelpAuto := .T.
		lMsErroAuto := .F.

		Processa({|| MATA410(_aCabec, {} , 5) },"Eliminando pedido: " + (cAliasTRB)->C5_NUM)

		_aCabec		:= {}

		If lMsErroAuto

			Conout("Erro no log!")
			Conout("Erro no log!")
				//MOSTRAERRO()
			aErros 	:= GetAutoGRLog() //retorna o erro encontrado no execauto.
			For nErros := 1 To Len( aErros )
				cStrErro += ( aErros[ nErros ] + chr(10)+chr(13) )
			Next nErros

			Conout(cStrErro)

		EndIf

		(cAliasTRB)->(dbSkip())
	End

	RestArea(aAreaSC5)
	RestArea(aAreaSC6)

Return()
