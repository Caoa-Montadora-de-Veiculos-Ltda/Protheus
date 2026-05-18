#INCLUDE 'TOTVS.CH'
#INCLUDE 'PROTHEUS.CH'

/*---------------------------------------------------------------------------------------
{Protheus.doc} ZGENSCR
Função genérica que cria registro na tabela SCR.
@class    	Nao Informado
@from       Nao Informado
@param      Nao Informado
@attrib    	Nao Informado
@protected  Nao Informado
@author     DAC Denilso  
@single		14/07/2025
@version    Nao Informado
@since      Nao Informado  
@return    	Logico
@sample     Nao Informado
@obs        Creditos Jedielson Rodrigues
@project    CAOA - GAP420  Alçada de emissao de nf no Protheus
@menu       Nao Informado
@history    DAC - Denilso  26/09/2025
			Alterado para atender centro de Custo
@See        
--------------------------------------------------------------------------------------*/
Function U_ZGENSCR(_cDoc, _cTipoSCR, _cGrupo, _cObs)
Local _cFilSCR   	:= AllTrim(FWxFilial("SCR"))							As CHARACTER    
Local _cAliasPesq  	:= GetNextAlias()										As CHARACTER
Local _cUserOri  	:= ""													As CHARACTER
Local _cItGrp    	:= ""													As CHARACTER										
Local _cNivel    	:= ""													As CHARACTER	
Local _cAuxNivel 	:= ""													As CHARACTER
Local _cCCusto		:= ""													As CHARACTER
Local _cMens		:= ""													As CHARACTER
Local _cTipoLim																As CHARACTER
Local _cAprovOri	:= ""													As CHARACTER

Local _lFirstNiv 	:= .T.													As LOGICAL
Local _lRet 		:= .F. 													As LOGICAL

Local _nRegZZR																As NUMERIC
Local _nPos																	As NUMERIC

Local _dDataRef  	:= dDatabase											AS Date

Local _aArea     	:= FwGetArea() 											As ARRAY
Local _aMsg			:= {}													As ARRAY
Local _cTpdocPar   	:= AllTrim(SuperGetMv("CAOA_NFR09", .F., "ZR"))			As CHARACTER
Local _cAprovFixo   := AllTrim(SuperGetMv("CAOA_NFR19", .F., ""))			As CHARACTER
Local _lAprovFixo	:= .F. 													As LOGICAL
Local _aGrvSCR		:= {}													As ARRAY
Local _aGrvCmp		:= {}													AS ARRAY

Default _cDoc     	:= ""
Default _cTipoSCR 	:= ""
Default _cGrupo   	:= ""
Default _cObs    	:= ""

BeGin Sequence
	If Empty(_cDoc) .Or. Empty(_cTipoSCR) //.Or. Empty(_cGrupo)
		Break 
	Endif 
	//SAL->(dbSetOrder(2))
	//If !SAL->(MsSeek(xFilial("SAL",cFilAnt)+_cGrupo))
	//	Break 
	//Endif 
	ZZR->(dbSetOrder(1))
	If !ZZR->(MsSeek(FwxFilial("ZZR") + _cDoc  ))
		Break 
	Endif 
	_cCCusto := ZZR->ZZR_CC
	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
		SELECT 	ISNULL( SAL.R_E_C_N_O_, 0)   AS  NREGSAL
				,ISNULL( SAK.R_E_C_N_O_, 0)  AS  NREGSAK
				,ISNULL( DBL.R_E_C_N_O_, 0)  AS  NREGDBL
		FROM  	%Table:SAL% SAL
		JOIN %Table:DBL% DBL
			ON  DBL.%NotDel% 
			AND DBL.DBL_FILIAL 	= %xFilial:DBL%
			AND DBL.DBL_GRUPO	= SAL.AL_COD
			AND DBL.DBL_CC		= %Exp:_cCCusto% 
		JOIN %Table:SAK% SAK
			ON  SAK.%NotDel% 
			AND SAK.AK_FILIAL 	= %xFilial:SAK%
			AND SAK.AK_COD		= SAL.AL_APROV
		WHERE 	SAL.%notDel% 
			AND SAL.AL_FILIAL 	= %xFilial:SAL%
			AND SAL.AL_DOCZR	= 'T'
			AND SAL.AL_MSBLQL  <> '1'
		ORDER BY SAL.AL_ITEM 	
	EndSql
	if (_cAliasPesq)->(Eof()) .OR. (_cAliasPesq)->NREGSAL == 0
		Aadd(_aMsg, "Não existe cadastro para Aprovadores neste centro de Custo "+ _cCCusto)
		_lRet := .F. 
		Break

	Endif 
	_nRegZZR := ZZR->(Recno())		
	(_cAliasPesq)->(DbGotop())
	//While SAL->(!Eof()) .And. FwxFilial("SAL")+_cGrupo == SAL->(AL_FILIAL+AL_COD)
	While (_cAliasPesq)->(!Eof())
		If (_cAliasPesq)->NREGSAL == 0
			(_cAliasPesq)->(DbSkip())
			Loop
		Endif 
		SAL->(DbGoto((_cAliasPesq)->NREGSAL))
		SAK->(DbGoto((_cAliasPesq)->NREGSAK))
		DBL->(DbGoto((_cAliasPesq)->NREGDBL))

		_cGrupo    	:= SAL->AL_COD
		_cUserOri  	:= SAL->AL_USER 
		_cAprovOri 	:= SAL->AL_APROV  
		_cNivel    	:= SAL->AL_NIVEL
		_cItGrp	  	:= SAL->AL_ITEM
		_cTipoLim	:= SAK->AK_TIPO

        If _lFirstNiv
            _cAuxNivel := SAL->AL_NIVEL
            _lFirstNiv := .F.
		EndIf
		_aGrvCmp := {}
		AAdd(_aGrvCmp, {"CR_FILIAL"	, _cFilSCR})
		AAdd(_aGrvCmp, {"CR_NUM"	, _cDoc})
		AAdd(_aGrvCmp, {"CR_TIPO"	, _cTipoSCR})
		AAdd(_aGrvCmp, {"CR_NIVEL"	, _cNivel})
		AAdd(_aGrvCmp, {"CR_USER"	, _cUserOri})
		AAdd(_aGrvCmp, {"CR_APROV"	, _cAprovOri})
		AAdd(_aGrvCmp, {"CR_STATUS"	, IIF(SAL->AL_NIVEL == _cAuxNivel  ,"02","01")})
		AAdd(_aGrvCmp, {"CR_TOTAL"	, 0})
		AAdd(_aGrvCmp, {"CR_EMISSAO", _dDataRef})
		AAdd(_aGrvCmp, {"CR_MOEDA"	, 0})
		AAdd(_aGrvCmp, {"CR_TXMOEDA", 0})
		AAdd(_aGrvCmp, {"CR_GRUPO"	, _cGrupo})
		AAdd(_aGrvCmp, {"CR_ITGRP"	, _cItGrp})
		AAdd(_aGrvCmp, {"CR_OBS"	, _cObs})
		AAdd(_aGrvCmp, {"CR_TIPOLIM", _cTipoLim})  

		If SCR->(FieldPos("CR_XDTRCLI")) > 0 .And. _cTipoSCR $ _cTpdocPar
			AAdd(_aGrvCmp, {"CR_XDTRCLI", ZZR->ZZR_DTRCLI})
		Endif 
		Aadd (_aGrvSCR, _aGrvCmp)

		If !Empty(_cAprovFixo) .And. _cAprovOri == _cAprovFixo
			_lAprovFixo := .T.
		Endif 
		(_cAliasPesq)->( dbSkip() )
	EndDo
	//Verifica se o aprovador fixo foi incluido no Grupo Caso não inclui Aprovador
	If !Empty(_cAprovFixo) .And. !_lAprovFixo
		U_Z2GENSCRGrvFixo(_cAprovFixo, @_aGrvSCR, _cDoc, _cTipoSCR, _cTpdocPar, _cObs)
	Endif 
	//Gravar dados na SCR 
	U_Z1GENSCRGrv(_aGrvSCR)	

	ZZR->(DbGoto(_nRegZZR))
	_lRet	:= .T.
    U_ZFAT31ES(_cTipoSCR, ZZR->ZZR_NUM, ZZR->ZZR_PRODUT, /*_cAssunto*/, ZZR->(Recno()))   

End Sequence 

If Len(_aMsg) > 0
	_cMens := ""
	For _nPos := 1 To Len(_aMsg)
		_cMens += CRLF+ _aMsg[_nPos]
	Next 
	//Gravar msgem na Trilha Solicitação	
	U_ZFT31ZZR(/*Tipo*/, /*Pedido*/, /*Nota*/, /*Serie*/, /*Chassi*/, /*Status*/, _cMens)
    U_ZGenConOut("ZFATF031 "+_cMens,"ZFATF31A-U_ZGENSCR")
	FWAlertWarning(_cMens,"ATENCAO")
Endif 
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
FWRestArea(_aArea)
Return _lRet 



//Efetua gravação do novo registro SCR
Function U_Z2GENSCRGrvFixo(_cAprovFixo, _aGrvSCR, _cDoc, _cTipoSCR, _cTpdocPar, _cObs)
Local _cNivel														As CHARACTER
Local _cUserOri														AS CHARACTER
Local _dDataRef  := dDatabase										AS Date
Local _cItGrp														AS CHARACTER
Local _cAprovOri													AS CHARACTER
Local _cGrupo														AS CHARACTER
Local _nPosCpo														AS NUMERIC
Local _aGrvCmp														AS ARRAY

Begin Sequence 
	_cNivel		:= StrZero(Len(_aGrvSCR) + 1, TamSX3("CR_NIVEL")[1])
	_cItGrp	  	:= StrZero(Len(_aGrvSCR) + 1, TamSX3("CR_NIVEL")[1])

	SAK->(DbSetOrder(1)) 
	SAK->(DbSeek(FwXFilial("SAK")+_cAprovFixo))  //procuro cadastro do aprovador no SAK
	_cUserOri  	:= SAK->AK_USER 
	_cAprovOri 	:= SAK->AK_COD  
	_nPosCpo 	:= aScan( _aGrvSCR[1], { | x | x[1] == "CR_GRUPO" } )
	If _nPosCpo > 0
		_cGrupo	:= _aGrvSCR[1,_nPosCpo,2]
	Endif 	
	_aGrvCmp := {}
	AAdd(_aGrvCmp, {"CR_FILIAL"	, AllTrim(FWxFilial("SCR"))})
	AAdd(_aGrvCmp, {"CR_NUM"	, _cDoc})
	AAdd(_aGrvCmp, {"CR_TIPO"	, _cTipoSCR})
	AAdd(_aGrvCmp, {"CR_NIVEL"	, _cNivel })
	AAdd(_aGrvCmp, {"CR_USER"	, _cUserOri})
	AAdd(_aGrvCmp, {"CR_APROV"	, _cAprovOri})
	AAdd(_aGrvCmp, {"CR_STATUS"	, "01"})
	AAdd(_aGrvCmp, {"CR_TOTAL"	, 0})
	AAdd(_aGrvCmp, {"CR_EMISSAO", _dDataRef})
	AAdd(_aGrvCmp, {"CR_MOEDA"	, 0})
	AAdd(_aGrvCmp, {"CR_TXMOEDA", 0})
	AAdd(_aGrvCmp, {"CR_GRUPO"	, _cGrupo})
	AAdd(_aGrvCmp, {"CR_ITGRP"	, _cItGrp})
	AAdd(_aGrvCmp, {"CR_OBS"	, _cObs})
	AAdd(_aGrvCmp, {"CR_TIPOLIM", "D"})

	If SCR->(FieldPos("CR_XDTRCLI")) > 0 .And. _cTipoSCR $ _cTpdocPar
		AAdd(_aGrvCmp, {"CR_XDTRCLI", ZZR->ZZR_DTRCLI})
	Endif 
	Aadd(_aGrvSCR, _aGrvCmp)
End Sequence

Return Nil



//Efetua gravação do novo registro SCR
Function U_Z1GENSCRGrv(_aGrvSCR)
Local _nPos 													As NUMERIC
Local _nCount 													As NUMERIC

	For _nPos := 1 To Len(_aGrvSCR)
		If Reclock("SCR",.T.)
			For _nCount := 1 To Len(_aGrvSCR[_nPos])
				SCR->(FieldPut( FieldPos( _aGrvSCR[_nPos, _nCount, 1] ), _aGrvSCR[_nPos, _nCount, 2] ))
			Next 	
			SCR->(MsUnlock())
		Endif 
	Next
Return Nil
