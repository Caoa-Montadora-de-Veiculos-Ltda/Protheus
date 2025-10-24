#Include "Protheus.ch"

Static CrLf      := (Chr(13)+Chr(10))

/*/{Protheus.doc} MS520DEL
//Executado antes da exclusão do registro da tabela SF2: 
//Esse ponto de entrada está localizado na função MaDelNfs e é executado antes da exclusão do registro da tabela SF2.
@author 	rafael.melo
@since 		08/06/2017
@version 	undefined
@obs 
@see https://tdn.totvs.com/display/public/PROT/MS520DEL
@history    16/05/2025 -  GAP228 -Integração Faturamento Autoware 	- DAC Denilso
			Ajustes em relação a exclusão do VRK para nova integração Autoware
@type function
/*/

User Function MS520DEL()
Local _aArea		:= GetArea()							As Array
Local _lRet 		:= .F.									As Logical

	_lRet := MS520DEL01()

RestArea(_aArea)
Return _lRet 


Static Function MS520DEL01()
Local _cQuery		:= ""									As Character
Local _cStCancela 	:= SuperGetMV("CMV_TESTSG",.F.,"151")	As Character
Local _cFilPrv		:= ""									As Character
Local _cCodPrv		:= ""									As Character
Local _cMens 		:= ""									As Character	

Local _nStatus 		:= 0									As Numeric

Local _lRet 		:= .F.									As Logical

	//If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Anapolis
	//GAP351 - Fontes com código da Empresa fixos	
	If U_ZGENUSER( /*RetCodUsr()*/ ,"MS520DEL_X1" ,/*.T.*/, .t. )
		//Atualizar SAP
		If Findfunction("U_CMVSAP14")
			U_CMVSAP14("0")
		EndIf

    	SDB->(DbSetOrder(1))
    	If !SDB->(DbSeek(xFilial("SDB")+SD2->D2_COD+SD2->D2_LOCAL+SD2->D2_NUMSEQ))
			Return _lRet
		Endif 
    	VV1->(DbSetOrder(2))
    	If !VV1->(DbSeek(xFilial("VV1")+SDB->DB_NUMSERI))
			Return _lRet
		Endif 
    	VV1->(RecLock("VV1",.F.))
    	VV1->VV1_SITVEI := "0"
    	VV1->VV1_ULTMOV := "E"
    	VV1->(MsUnLock())

		SC6->(DbSetOrder(1))
		If !SC6->(DbSeek(xFilial("SC6")+SD2->D2_PEDIDO+SD2->D2_ITEMPV)) .And. !Empty(Alltrim(SC6->C6_PEDCLI))
			Return _lRet
		Endif 
		If RecLock("SC6",.F.)
			SC6->C6_XRESSTA :=  _cStCancela
		Endif 


		_cQuery := " UPDATE " + RetSqlName("VRK") + " VRK "
		_cQuery += " SET 	VRK.VRK_ITETRA 		= ' ' "
		_cQuery += "		, VRK.VRK_NUMTRA 	= ' ' "
		//Inicialmente não cancelar o VRK caso seja necessário o cancelamenteo também cancelar o SC6
		//_cQuery += "			VRK.VRK_CANCEL = '1' " 
    	//_cQuery += " WHERE   VRK.VRK_CHASSI = '" + SDB->DB_NUMSERI + "' "
    	_cQuery += " WHERE  VRK.D_E_L_E_T_ 	= ' '  "
		_cQuery += "  	AND VRK_FILIAL 		= '" + xFilial("VRK") + "'" 
 		_cQuery += " 	AND	VRK.VRK_CHASSI 	= '" + SDB->DB_NUMSERI + "' "
    	_cQuery += "    AND VRK.VRK_ITETRA 	<> ' ' "
		//GAP228 -Integração Faturamento Autoware
		If VRK->(FieldPos("VRK_XID")) > 0 .And. !Empty(SC6->C6_XIDITEM)
			If ValType(VRK->VRK_XID) == "N" 
				_cQuery += " AND VRK.VRK_XID  = " + SC6->C6_XIDITEM
			Else 
				_cQuery += " AND VRK.VRK_XID  = '" + SC6->C6_XIDITEM +"' "
			Endif
		Endif 
    
		/* PODE RETORNAR MAIS DE UM
    	_cQuery += " 	AND VRK.VRK_PEDIDO = (  SELECT VRJ.VRJ_PEDIDO "
    	_cQuery += "                      		FROM " + RetSqlName("VRJ") + " VRJ "
    	_cQuery += "                    		WHERE   VRJ.D_E_L_E_T_  = ' '  " 
    	_cQuery += "  	               				AND VRJ_FILIAL 		= '" + xFilial("VRJ") + "'" 
    	_cQuery += "              					AND VRJ.VRJ_PEDCOM  = '" + SC6->C6_PEDCLI + "') "
		*/
     	_nStatus := TCSqlExec(_cQuery)
 		If (_nStatus < 0)
    	    MsgStop("TCSQLError() " + TCSQLError(), "Erro atualizacao VRK")                                    
    	EndIf

		if U_fPedZero(SC6->C6_PEDCLI, SC6->C6_XIDITEM, SC6->C6_CLI, SC6->C6_LOJA)
			_cQuery := ""
			_cQuery += " UPDATE "+RetSqlName("VRJ")
			_cQuery += " SET VRJ_STATUS = 'A' ,"
			_cQuery += "     VRJ_XINTEG = ' ' "
			_cQuery += " WHERE  VRJ_FILIAL = '" + xFilial("VRJ") + "'" 
			_cQuery += "    AND VRJ_PEDCOM = '" + SC6->C6_PEDCLI + "'"
			_cQuery += "    AND D_E_L_E_T_ = ' '"
			_nStatus := TCSqlExec(_cQuery)

			If (_nStatus < 0)
				MsgStop("TCSQLError() " + TCSQLError(), "Erro atualizacao VRJ")                                    
			EndIf
		Endif 	
		If RecLock("SC6",.F.)
			_cFilPrv		:= SC6->C6_XFILPVR
			_cCodPrv 		:= SC6->C6_XCODPVR
			_cMens 			:= "Cancelamento da nota Fiscal "+SD2->D2_DOC+" Serie "+SD2->D2_SERIE+ ", Previsao: "+AllTrim(SC6->C6_XFILPVR)+" "+SC6->C6_XCODPVR
			SC6->C6_XRESSTA := _cStCancela    //indica status de Cancelado a nota fiscal
			SC6->C6_XFILPVR	:= "" 
			SC6->C6_XCODPVR := ""
			SC6->C6_XNUMTRA := ""
			//If !Empty(SC6->C6_CHASSI) .And. SC6->C6_QTDLIB == 0
			//	SC6->C6_QTDLIB := SC6->C6_QTDVEN
			//Endif  
			SC6->C6_MOPC    := AllTrim(SC6->C6_MOPC) + CrLf + Upper(_cMens) + CrLf
			SC6->(MsUnlock())
		Endif 
		//Atualizar observação ZZN

		If ZZN->(DbSeek(_cFilPrv+_cCodPrv)) .And. RecLock("ZZN",.F.)
        	ZZN->ZZN_OBS    := AllTrim(ZZN->ZZN_OBS) +CrLf+  Upper(_cMens)
			ZZN->ZZN_STATUS	:= "X"
			ZZN->(MsUnlock())
		Endif 
	//ElseIf ( ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) .Or. ( AllTrim(FwCodEmp()) == "9010" .And. AllTrim(FwFilial()) == "HAD1" ) ) //Empresa 02-Franco da Rocha | 90- HMB
	//GAP351 - Fontes com código da Empresa fixos	
	ElseIf U_ZGENUSER( /*RetCodUsr()*/ ,"MS520DEL_X2" ,/*.T.*/, .t. )	
		If Findfunction("U_ZSAPF014")
			U_ZSAPF014("0")
		EndIf
	EndIf
	_lRet := .T.

Return _lRet

/*
User Function M521DNFS

Return .T.

User Function MSD2520
D2_DOC
Return .T.

User Function SF2520E
SF2->F2_DOC
Return .T.
*/
