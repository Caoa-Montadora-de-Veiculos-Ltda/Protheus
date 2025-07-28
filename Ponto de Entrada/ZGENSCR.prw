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
@history    
@See        
--------------------------------------------------------------------------------------*/
Function U_ZGENSCR(cDoc, cTipoDoc, cGrupo, _cObs)
Local cFilSCR   := AllTrim(FWxFilial("SCR"))				As CHARACTER                                          
Local cUserOri  := " "										As CHARACTER
Local cItGrp    := " "										As CHARACTER										
Local cNivel    := " "										As CHARACTER	
Local cAuxNivel := " "										As CHARACTER
Local cAprovOri	:= ""
Local lFirstNiv := .T.										As LOGICAL
Local _lRet 	:= .F. 										As LOGICAL

Local _nRegZZR												As NUMERIC

Local dDataRef  := dDatabase								AS Date

Local aArea     := FwGetArea() 								As ARRAY

Default cDoc     := " "
Default cTipoDoc := " "
Default cGrupo   := " "
Default _cObs    := " "

BeGin Sequence
	If Empty(cDoc) .Or. Empty(cTipoDoc) .Or. Empty(cGrupo)
		Break 
	Endif 
	SAL->(dbSetOrder(2))
	If !SAL->(MsSeek(xFilial("SAL",cFilAnt)+cGrupo))
		Break 
	Endif 
	ZZR->(dbSetOrder(1))
	If !ZZR->(MsSeek(FwxFilial("ZZR") + cDoc  ))
		Break 
	Endif 
	_nRegZZR := ZZR->(Recno())		

	While SAL->(!Eof()) .And. FwxFilial("SAL")+cGrupo == SAL->(AL_FILIAL+AL_COD)
		cGrupo    := SAL->AL_COD
		cUserOri  := SAL->AL_USER 
		cAprovOri := SAL->AL_APROV  
		cNivel    := SAL->AL_NIVEL
		cItGrp	  := SAL->AL_ITEM

        If lFirstNiv
            cAuxNivel := SAL->AL_NIVEL
            lFirstNiv := .F.
		EndIf

		Reclock("SCR",.T.)
			SCR->CR_FILIAL	:= cFilSCR
			SCR->CR_NUM		:= cDoc
			SCR->CR_TIPO	:= cTipoDoc
			SCR->CR_NIVEL	:= cNivel
			SCR->CR_USER	:= cUserOri
			SCR->CR_APROV	:= cAprovOri
			SCR->CR_STATUS	:= IIF(SAL->AL_NIVEL == cAuxNivel  ,"02","01")
			SCR->CR_TOTAL	:= 0
			SCR->CR_EMISSAO	:= dDataRef
			SCR->CR_MOEDA	:= 0
			SCR->CR_TXMOEDA	:= 0
			SCR->CR_GRUPO	:= cGrupo
			SCR->CR_ITGRP 	:= cItGrp	
			SCR->CR_OBS     := _cObs
		SCR->(MsUnlock())
		SAL->( dbSkip() )
	EndDo

	ZZR->(DbGoto(_nRegZZR))
	If 	Reclock("ZZR",.F.)
		ZZR->ZZR_STATUS := "2"
		ZZR->(MsUnlock())
	Endif
	_lRet	:= .T.
    //Verifica se precisa enviar e-mail para solicitante
    U_ZFAT31ES(cTipoDoc, ZZR->ZZR_NUM, ZZR->ZZR_PRODUT, /*_cAssunto*/, ZZR->(Recno()))    

End Sequence 

FWRestArea(aArea)
Return _lRet 
