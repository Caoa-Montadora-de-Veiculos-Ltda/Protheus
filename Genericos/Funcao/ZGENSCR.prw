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
Local _cFilSCR   	:= AllTrim(FWxFilial("SCR"))				As CHARACTER    
Local _cAliasPesq  	:= GetNextAlias()								As CHARACTER
Local _cUserOri  	:= ""										As CHARACTER
Local _cItGrp    	:= ""										As CHARACTER										
Local _cNivel    	:= ""										As CHARACTER	
Local _cAuxNivel 	:= ""										As CHARACTER
Local _cCCusto		:= ""										As CHARACTER
Local _cMens		:= ""										As CHARACTER
Local _cAprovOri	:= ""
Local _lFirstNiv 	:= .T.										As LOGICAL
Local _lRet 		:= .F. 										As LOGICAL

Local _nRegZZR													As NUMERIC
Local _nPos														As NUMERIC

Local dDataRef  	:= dDatabase								AS Date

Local aArea     	:= FwGetArea() 								As ARRAY
Local _aMsg			:= {}										As ARRAY

Default _cDoc     	:= ""
Default _cTipoSCR 	:= ""
Default _cGrupo   	:= ""
Default _cObs    	:= ""

BeGin Sequence
	If Empty(_cDoc) .Or. Empty(_cTipoSCR) .Or. Empty(_cGrupo)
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
		SELECT 	ISNULL( SAL.R_E_C_N_O_, 0)  AS  NREGSAL
		FROM  	%Table:SAL% SAL
		JOIN %Table:DBL% DBL
			ON  DBL.%NotDel% 
			AND DBL.DBL_FILIAL 	= %xFilial:DBL%
			AND DBL.DBL_GRUPO	= SAL.AL_COD
			AND DBL.DBL_CC		= %Exp:_cCCusto% 
		WHERE 	SAL.%notDel% 
			AND SAL.AL_FILIAL 	= %xFilial:SAL%
			AND SAL.AL_DOCZR	= 'T'
			AND SAL.AL_MSBLQL  <> '1'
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
		_cGrupo    	:= SAL->AL_COD
		_cUserOri  	:= SAL->AL_USER 
		_cAprovOri 	:= SAL->AL_APROV  
		_cNivel    	:= SAL->AL_NIVEL
		_cItGrp	  	:= SAL->AL_ITEM

        If _lFirstNiv
            _cAuxNivel := SAL->AL_NIVEL
            _lFirstNiv := .F.
		EndIf

		Reclock("SCR",.T.)
			SCR->CR_FILIAL	:= _cFilSCR
			SCR->CR_NUM		:= _cDoc
			SCR->CR_TIPO	:= _cTipoSCR
			SCR->CR_NIVEL	:= _cNivel
			SCR->CR_USER	:= _cUserOri
			SCR->CR_APROV	:= _cAprovOri
			SCR->CR_STATUS	:= IIF(SAL->AL_NIVEL == _cAuxNivel  ,"02","01")
			SCR->CR_TOTAL	:= 0
			SCR->CR_EMISSAO	:= dDataRef
			SCR->CR_MOEDA	:= 0
			SCR->CR_TXMOEDA	:= 0
			SCR->CR_GRUPO	:= _cGrupo
			SCR->CR_ITGRP 	:= _cItGrp	
			SCR->CR_OBS     := _cObs
		SCR->(MsUnlock())
		//SAL->( dbSkip() )
		(_cAliasPesq)->( dbSkip() )
	EndDo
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
FWRestArea(aArea)
Return _lRet 
