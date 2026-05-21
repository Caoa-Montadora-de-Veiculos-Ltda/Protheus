#Include "TOTVS.ch"
#INCLUDE "PROTHEUS.CH"
#INCLUDE 'XMLXFUN.CH'
#INCLUDE "FWADAPTEREAI.CH"
#INCLUDE "TBICONN.CH"
#DEFINE _CEOL CHR(13)+CHR(10)   //final de linha

#DEFINE WMSA33211 "WMSA33211"
#DEFINE WMSA33216 "WMSA33216"
#DEFINE WMSA33225 "WMSA33225"



//#DEFINE CRLF chr(13) + chr(10)  //final de linha

/*---------------------------------------------------------------------------------------
{Protheus.doc} ZPCPJ002
Rdmake 	JOB Processar Importacao recebida do MES BackFlushu 
@class    	Nao Informado
@from       Nao Informado
@param      _lJob
@attrib    	Nao Informado
@protected  Nao Informado
@author     Evandro Mariano 
@single		04/05/2022
@version    Nao Informado
@since      Nao Informado  
@return    	Nil
@sample     Nao Informado
@obs         
@project    CAOA - Processo Backflush 4_0
@menu       Nao Informado
@history    DAC 19/11/2024 - GAP300 - Ajuste em filiais select 
			DAC 27/11/2025 GAP490  Revitaliza??o Pagamento Emprestimo Backflush
/*/


Static _lJob 	:= .T.


/*/{Protheus.doc} ZPCPJ003

@author 	Reinaldo Rabelo
@since 		22/11/2025
@version 	undefined
@param 		
@type 		function
@ Obs		
/*/

User Function ZPCPJ003(_cServWMS)
Local lRet       := .T.											As Logical
Local lChkSepara := .T.											As Logical
Local lContinua  := .T.											As Logical
Local cListIdDcf := ""											As Character 
Local xErro      := ""											As Character 	
//Local cArmazem   := "PRD"										As Character 	
Local nI		 := 0											As Numeric
Local nErro      := 0											As Numeric
Local aAreaSB1	 := SB1->( GetArea() )							As Array
Local cAliasD12  := Nil											As Character 
Local oOrdSerRev := Nil											As object
Local oOrdSerExe := Nil											As object	
Local oRegraConv := Nil											As object
Local oMoviServ	 := WMSBCCMovimentoServico():New()				As object
Local lExAuSpCp  := SuperGetMV("MV_WMSEASC",.F.,.F.)			As Logical
Local _aErroPagto:= {}											As Array
Local aIDDcf	 := {}											As Array
Local _cData     := DtoS(MVUlmes())//DtoS(Date() - 7)
Private cAliasQry  := GetNextAlias()

Default _cServWMS := '205'
	DbSelectArea("SD3")	
	U_fSetDCF("",  _cServWMS , .T.)

	if Select(cAliasQry) >0 
		DbSelectArea(cAliasQry)
		(cAliasQry)->(DbCloseArea())
	EndIf 

	cQuery := GetDCF(_cServWMS)
	DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasQry, .T., .T. )
	DbSelectArea(cAliasQry)
	While (cAliasQry)->(!Eof())
			
		IF Empty( (cAliasQry)->ZI_DOCEMPR )
			SD3->(DbGoto((cAliasQry)->NREGSD3))
			
			SZI->(RecLock('SZI', .T. ))
				SZI->ZI_FILIAL 		:= FwXFilial("SZI")
				SZI->ZI_CODPRD 		:= SD3->D3_COD //_cProdPai
				SZI->ZI_LOCAL  		:= SD3->D3_LOCAL
				SZI->ZI_QTDEMPR		:= SD3->D3_QUANT
				SZI->ZI_DOCEMPR 	:= SD3->D3_DOC
				SZI->ZI_OPEMPR		:= (cAliasQry)->ZZ_OP
				SZI->ZI_DATEMP		:= SD3->D3_EMISSAO 
				SZI->ZI_HOREMP		:= SubsTr(Time(),1,5)
				SZI->ZI_STATUS		:= "-"				// 1=Nao Pago;2= Pago Parcial;3=Pago Total; '-'=Processando
				SZI->ZI_SEQD3E		:= SD3->D3_NUMSEQ 
			SZI->(MsUnlock())

		endif
		(cAliasQry)->(DbSkip())
	EndDo
	
	(cAliasQry)->(DbGoTop())
	(cAliasQry)->(dbEval({|| aAdd( aIDDcf,{(cAliasQry)->DCF_ID,(cAliasQry)->RECNODCF,(cAliasQry)->DCF_DATA })}))
	//(cAliasQry)->(dbEval({|| aAdd( aRecDcf,(cAliasQry)->RECNODCF)}))
	(cAliasQry)->(dbCloseArea())
	
	If !_lJob
		ProcRegua( Len( aIDDcf ) * 2 )
	EndIf
	
	WMSCTPENDU() // Cria as temporarias - FORA DA TRANSACAO
	WMSCTPRGCV() // Cria tabela temporaria - Convocacao
	
	If Len( aIDDcf ) > 0

		oOrdSerExe := WMSDTCOrdemServicoExecute():New()
		oRegraConv := WMSBCCRegraConvocacao():New()

		oOrdSerExe:SetArrLib(oRegraConv:GetArrLib())
		
		For nI := 1 To Len( aIDDcf )
			If !_lJob
				IncProc("Proc Emprestimo IDDCF: " + aIDDcf[nI,1] + " ... ")
			EndIf
			cIDdcf     := aIDDcf[nI,2]
			
			If ValD13(aIDDcf[nI,1], StoD(aIDDcf[nI,3]))
				Loop
			EndIf
			cListIdDcf := ""
			//oOrdSerExe:SetIdDCF(cIDdcf)
			oOrdSerExe:GoToDCF(cIDdcf ) // j? executa o LoadData()
			
			//If oOrdSerExe:LoadData()
				If (lContinua := oOrdSerExe:ExecuteDCF()) .And. (lChkSepara := oOrdSerExe:oServico:ChkSepara()) .And. oOrdSerExe:GetOrigem() == "SC9"
					// Monta lista de ordem de servico executada
					cListIdDcf += "'" + aIDDcf[nI,1] + "'," 
				EndIf
			//EndIf

			If !lContinua
				lRet := .F.
			EndIf

			//If lRet .And. !Empty(oRegraConv:GetArrLib())
				oRegraConv:LawExecute()
			//EndIf

			// Verifica se ha mensagem de inconsistencia e o parametro de execucao automatica de separacao completa
			If !Empty(oOrdSerExe:aWmsAviso) .And. lExAuSpCp .And. !Empty(cListIdDcf)
				// Ajusta lista de ordem de servico executada
				cListIdDcf := SubsTr(cListIdDcf,1,Len(cListIdDcf)-1)
				oOrdSerRev := WMSDTCOrdemServicoReverse():New()
				oOrdSerRev:RevPedAut(cListIdDcf)
			EndIf

			If !lRet
				__cErro	:=	oOrdSerExe:GetErro()
				xErro += __cErro + CRLF
				aadd(_aErroPagto, {'zFinOSWms', "Erro Execucao OS WMS : "+__cErro})
			EndIf
		Next nI
		Memowrite("\backflush\logs\erro_dcf.txt", xErro )
		xErro := ""
		
	EndIf  	
	
	cAliasD12 := GetNextAlias()
	
	BeginSql Alias cAliasD12
		SELECT D12.R_E_C_N_O_ RECNOD12,D12.D12_DOC,D12.D12_IDDCF 
			FROM %Table:D12% D12
		WHERE D12.D12_FILIAL = %xFilial:D12%
			AND D12.%NotDel%
			AND D12.D12_STATUS IN ('-','2','4')
            AND D12.D12_SERVIC = '205'
            AND D12.D12_ORIGEM = 'SD3'
        	AND D12.D12_DTGERA >= %Exp:_cData%
        ORDER BY D12_IDDCF
	EndSql
			//AND D12.D12_DOC    = 'c00006J34'
	aIDDcf := {}
	(cAliasD12)->(DbGoTop())
	
	Do While (cAliasD12)->(!Eof())
		
		If !_lJob
			IncProc("Proc Emprestimo D12: Doc - " + cValToChar((cAliasD12)->D12_DOC) + " ... ")
		EndIf

		If ValD13((cAliasD12)->D12_IDDCF) 
			fSetD13Status( (cAliasD12)->RECNOD12 )
			(cAliasD12)->(dbSkip())
			Loop
		EndIf

		oMoviServ:GoToD12((cAliasD12)->RECNOD12)
		// Finaliza movimento
		oMoviServ:SetQtdLid(oMoviServ:nQtdMovto)
		oMoviServ:dDtGeracao := dDataBase	//oOrdServ:GetData()
		oMoviServ:cHrGeracao := Time() 		//oOrdServ:GetHora()
		oMoviServ:dDtInicio  := dDataBase 	//oOrdServ:GetData()
		oMoviServ:cHrInicio  := Time() 		//oOrdServ:GetHora()
		// Atualiza o D12 para finalizado
		oMoviServ:SetStatus("1")
		oMoviServ:SetDataFim(dDataBase)
		oMoviServ:SetHoraFim(Time())
		oMoviServ:SetRecHum(IIF(Type("__cCodUser") == "C", __cCodUser, RetCodUsr()))
		
		If oMoviServ:GetAtuEst()== "1"
			If oMoviServ:oMovServic:ChkRecebi();       // Enderecamento, Cross Docking
				.Or. oMoviServ:oMovServic:ChkTransf()  // Transferencia // Desfragmentacao(Transferencia)
				lRet := oMoviServ:RecEnter()
			ElseIf oMoviServ:oMovServic:ChkSepara();   // Apanhe
				.Or. oMoviServ:oMovServic:ChkReabast() // (Re)Abastecimento
				lRet := oMoviServ:RecExit()
			EndIf 
		EndIf
 		
		If lRet
			oMoviServ:SetStatus("1")
			oMoviServ:UpdateD12(.T.)
			fSetD13Status( (cAliasD12)->RECNOD12 )
		ELSE
			__cErro := oMoviServ:GetErro()
			xErro += __cErro + CRLF
			aadd(_aErroPagto, {'zFinOSWms', "Erro Update D12 : "+__cErro})
		EndIf
		(cAliasD12)->(dbSkip())
	
	EndDo
	//----------------------------------------------------------------			
	
	(cAliasD12)->(dbCloseArea())  
	RestArea(aAreaSB1)
	oMoviServ:Destroy()						
	WMSDTPRGCV() // Destroy tabela temporaria - convocacao
	WMSDTPENDU() // Destroy as temporarias - FORA DA TRANSACAO
	Memowrite("\backflush\logs\erro_d12.txt", xErro )


	If _cServWMS == "205"
		lRet := u_fUpdD14() //--Verificar se devo incluir tratamento em caso de erro
	EndIf
	//zAjusteD14()

Return nErro

/*/{Protheus.doc} zAjusteD14

@author 	CAOA - 
@since 		01/08/2025
@version 	undefined
@param 		
@type 		function
@ Obs		
/*/

Static Function zAjusteD14()
Local cUpdate := ""

cUpdate += " UPDATE " + RetsqlName("D14") + " D14 "
cUpdate += " 				SET D14_QTDEP2 = 0 , "
cUpdate += "                    D14_QTDEPR = 0 , "
cUpdate += "                    D14_QTDSPR = 0  "
cUpdate += " WHERE D_E_L_E_T_ = ' ' "
cUpdate += "	AND (  D14.D14_QTDEST < 0 "
cUpdate += "        OR D14.D14_QTDES2 < 0  "
cUpdate += "        OR D14.D14_QTDEPR < 0 "
cUpdate += "        OR D14.D14_QTDEP2 < 0 "
cUpdate += "        OR D14.D14_QTDSPR < 0 "
cUpdate += "        OR D14.D14_QTDSP2 < 0 "
cUpdate += "        OR D14.D14_QTDEMP < 0 "
cUpdate += "        OR D14.D14_QTDEM2 < 0 "
cUpdate += "        OR D14.D14_QTDBLQ < 0"
cUpdate += "        OR D14.D14_QTDBL2 < 0"
cUpdate += "        OR D14.D14_QTDPEM < 0"
cUpdate += "        OR D14.D14_QTDPE2 < 0) "
cUpdate += "    AND D14_QTDEST <> 0 "

If TcSqlExec(cUpdate) < 0
	If _lJob
		Aadd(_aMensErro,"Erro ao zatualizar a D14")
	Else
		Help( ,, "Caoa",, TcSqlError() , 1, 0)
	EndIf
EndIf

cUpdate := ""

cUpdate += " UPDATE " + RetsqlName("D14") + " D14 "
cUpdate += " 				SET  D14.D14_QTDEP2   = 0  , "
cUpdate += "                     D14.D14_QTDEPR   = 0  , "
cUpdate += "                     D14.D14_QTDSPR   = 0  , "
cUpdate += "                     D14.D_E_L_E_T_   = '*', "
cUpdate += "                     D14.R_E_C_D_E_L_ = D14.R_E_C_N_O_ "
cUpdate += " WHERE D_E_L_E_T_ = ' ' "
cUpdate += "	AND (  D14.D14_QTDEST < 0 "
cUpdate += "        OR D14.D14_QTDES2 < 0  "
cUpdate += "        OR D14.D14_QTDEPR < 0 "
cUpdate += "        OR D14.D14_QTDEP2 < 0 "
cUpdate += "        OR D14.D14_QTDSPR < 0 "
cUpdate += "        OR D14.D14_QTDSP2 < 0 "
cUpdate += "        OR D14.D14_QTDEMP < 0 "
cUpdate += "        OR D14.D14_QTDEM2 < 0 "
cUpdate += "        OR D14.D14_QTDBLQ < 0"
cUpdate += "        OR D14.D14_QTDBL2 < 0"
cUpdate += "        OR D14.D14_QTDPEM < 0"
cUpdate += "        OR D14.D14_QTDPE2 < 0) "
cUpdate += "    AND D14_QTDEST <= 0 "

If TcSqlExec(cUpdate) < 0
	If _lJob
		Aadd(_aMensErro,"Erro ao zatualizar a D14")
	Else
		Help( ,, "Caoa",, TcSqlError() , 1, 0)
	EndIf
EndIf

Return

/*/{Protheus.doc} VALd13
Recebe 		
@author 	
@since 		08/12/2025
@version 	undefined
@param 		
@type 		function
@ Obs		
/*/

Static Function ValD13(cIdDCF,dData)
Local lRet      := .T.
Local cQuery    := ""
local cAliasD13 := GetNextAlias()
Default cIdDCF  := ""
Default dData   := Date()

cQuery += " WITH "
cQuery += " EMPRESTIMOS AS "
cQuery += " ("
cQuery += "     SELECT DISTINCT SD3.D3_DOC, SD3.D3_IDDCF "
cQuery += "     FROM " + RetSqlName("SD3") + " SD3 "
cQuery += "     WHERE   SD3.D_E_L_E_T_ = ' ' "
cQuery += "     	AND SD3.D3_FILIAL = '" + FwxFilial("SD3") + "' "
cQuery += "     	AND SD3.D3_TM     = '007' "
cQuery += "     	AND SD3.D3_EMISSAO > '" + DtoS(dData - 30 ) + "'"
cQuery += " ),"
cQuery += " D13EMP AS "
cQuery += " ("
cQuery += "     SELECT D13_LOCAL, D13_ENDER, D13_PRODUT, D13_DOC, D13_TM, D13_QTDEST, D13_DTESTO, D13_HRESTO,D13_IDDCF "
cQuery += "     FROM " + RetSqlName("D13") + " D13 "
cQuery += "     WHERE   D13.D_E_L_E_T_ = ' ' "
cQuery += "     	AND D13.D13_FILIAL = '" + FwxFilial("D13") + "' "
cQuery += "     	AND D13.D13_ORIGEM = 'SD3' "
cQuery += "     	AND D13.D13_TM     = '999' "
cQuery += "     	AND D13.D13_ENDER  = 'DCE01'"
cQuery += " )"
cQuery += " SELECT *"
cQuery += " FROM ("
cQuery += "     SELECT D3_DOC, RTRIM(D13_PRODUT) D13_PRODUT, D13_TM, D13_DTESTO, D13_HRESTO, "
cQuery += "         COUNT(*) OVER (PARTITION BY D3_DOC, D13_PRODUT) AS REPETICAO,"
cQuery += "         D3_IDDCF, D13_IDDCF "
cQuery += "     FROM EMPRESTIMOS "
cQuery += "     	JOIN D13EMP ON  EMPRESTIMOS.D3_DOC   = D13EMP.D13_DOC "
cQuery += "         		    AND EMPRESTIMOS.D3_IDDCF = D13EMP.D13_IDDCF "
cQuery += " ) X"
cQuery += " WHERE X.D13_IDDCF = '" + cIdDCF + "' "

DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasD13, .T., .T. )

If (cAliasD13)->(!Eof())
	lRet := .T.
	CONOUT("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZPCPJ002 - IDDCF " + cIdDCF + "] IDDCF ja existe na D13 ")	
else
	lRet := .F.
EndIf

(cAliasD13)->(DbCloseArea())

Return lRet

/*/{Protheus.doc} fSetD13Status
Recebe 		
@author 	
@since 		08/12/2025
@version 	undefined
@param 		
@type 		function
@ Obs		
/*/

Static function fSetD13Status(nRecno)
Local _nStatus := 0
Local cUpdate := ""

cUpdate := " Update " + RetSqlName("D12") + " Set D12_STATUS = '1' WHERE R_E_C_N_O_ =  " + alltrim(STr(nRecno)) + " "
_nStatus := TcSqlExec(cUpdate)


Return 


Static Function fSetSZZ(_cSeqSD3)

Local cUpdate := " "
Local lRet    := .T.

cUpdate += " UPDATE " + RetSqlName("SZZ") + " ZZ "
cUpdate += "	SET ZZ.ZZ_STATUS  = ' ', "
cUpdate += "		ZZ.ZZ_USUAPON = ' ', "
cUpdate += "		ZZ.ZZ_DTAPONT = ' ', "
cUpdate += "		ZZ.ZZ_HRAPONT = ' ', "
cUpdate += "		ZZ.ZZ_NSEQD3  = ' '  "
cUpdate += "	WHERE "
cUpdate += "			ZZ.ZZ_FILIAL = '" + FwxFilial('SZZ') + "' "
cUpdate += "		AND ZZ.ZZ_NSEQD3 = '" + _cSeqSD3    + "' "
cUpdate += "		AND ZZ.D_E_L_E_T_ = ' ' "

_nStatus := TcSqlExec(cUpdate)

if _nStatus < 0 
	conout("TCSQLError() " + TCSQLError())
	lRet := .F.
endif

Return lRet



Static Function GetDCF(_cServWMS)
Local cQuery := ""
Local cDataFec := DtoS(MVUlmes())
default _cServWMS = "205"

cQuery += " SELECT  NVL(ZI.ZI_DATEMP , ' ' ) as ZI_DATEMP  , "
cQuery += "         NVL(ZI.ZI_DOCEMPR, ' ' ) as ZI_DOCEMPR , "
cQuery += "         NVL(ZI.ZI_SEQD3E , ' ' ) as ZI_SEQD3E  , "
cQuery += "         NVL(ZI.ZI_OPEMPR , ' ' ) as ZI_OPEMPR  , "
cQuery += "         NVL(ZI.ZI_STATUS , ' ' ) AS ZI_STATUS  , "
cQuery += "         NVL(ZI.R_E_C_N_O_, 0   ) as RECSZI     , "
cQuery += "         NVL(ZI.ZI_FILIAL , ' ' ) AS ZI_FILIAL  , "
cQuery += "         NVL(ZI.ZI_CODPRD , ' ' ) AS ZI_CODPRD  , "
cQuery += "         NVL(ZI.ZI_LOCAL  , ' ' ) AS ZI_LOCAL   , "
cQuery += "         NVL(ZI.ZI_QTDEMPR, 0   ) AS ZI_QTDEMPR , "
cQuery += "         NVL(ZI.ZI_QTDPGEM, 0   ) AS ZI_QTDPGEM , "
cQuery += "         NVL(ZI.ZI_HOREMP , ' ' ) AS ZI_HOREMP  , "
cQuery += "         DCF.DCF_DATA   , "
cQuery += "         DCF.DCF_NUMSEQ , "
cQuery += "         DCF.DCF_ID     , "
cQuery += "         DCF.DCF_DOCTO  , "
cQuery += "         DCF.R_E_C_N_O_ RECNODCF,"
cQuery += "         DCF.DCF_STSERV , "
cQuery += "         DCF.DCF_LOCAL  , "
cQuery += "         DCF.DCF_HORA   , "
cQuery += "         DCF.DCF_QUANT  , "
cQuery += "         D12.D12_STATUS , "
cQuery += "         D12.D12_DOC    , "
cQuery += "         D12.D12_IDDCF  , "
cQuery += "         D12.R_E_C_N_O_ as REND12,"
cQuery += "         D3.R_E_C_N_O_  as NREGSD3,"
cQuery += "         ZZ.ZZ_OP "
cQuery += " FROM " + RetSqlName("DCF") + " DCF "

cQuery += " INNER JOIN " + RetSqlName("SD3") + " D3 "
cQuery += "     ON  D3.D3_FILIAL  = '" + FwxFilial('SD3') + "' "
cQuery += "     AND D3.D3_DOC     = DCF.DCF_DOCTO "
cQuery += "     AND D3.D3_NUMSEQ  = DCF.DCF_NUMSEQ "
cQuery += "     AND D3.D3_IDDCF   = DCF.DCF_ID "
cQuery += "     AND D3.D3_ESTORNO <> 'S' "
cQuery += "     AND D3.D3_CF      = 'DE0' "
cQuery += "     AND D3.D3_TM      = '007' "
cQuery += "     AND D3.D_E_L_E_T_ = ' ' "

cQuery += " LEFT JOIN " + RetSqlName("D12") + " D12 "
cQuery += "     ON  D12.D12_FILIAL = '" + FwxFilial('D12') + "'"
cQuery += " 	AND D12.D_E_L_E_T_ = ' '"
cQuery += "     AND D12.D12_SERVIC = '" + _cServWMS + "'"
cQuery += "     AND D12.D12_ORIGEM = 'SD3'"
cQuery += "     AND D12.D12_DOC    = DCF.DCF_DOCTO"
cQuery += "     AND D12.D12_IDDCF  = DCF.DCF_ID"
cQuery += "     AND D12.D12_DTGERA  > '" + cDataFec + "'"
//cQuery += " 	//AND D12.D12_STATUS IN ('-','2','4') "  //0=Estornada;1=Executada;2=Interrompida;3=Em Execução;4=A Executar"
//cQuery += "   //AND D12.D12_STATUS NOT IN ('0','1','3')"

cQuery += " LEFT JOIN " + RetSqlName("SZZ") + " ZZ"
cQuery += "     ON  ZZ.ZZ_FILIAL = '" + FwxFilial('SZZ') + "'"
cQuery += "     AND ZZ.ZZ_NSEQD3 = DCF.DCF_NUMSEQ"
cQuery += "     AND ZZ.D_E_L_E_T_ = ' '"

cQuery += " LEFT JOIN " + RetSqlName("SZI") + " ZI "
cQuery += "  	ON  ZI.ZI_FILIAL  = '" + FwxFilial('SZI') + "'"
cQuery += "     AND ZI.ZI_CODPRD  = D3_COD"
cQuery += "     AND ZI.ZI_DATEMP  >  '" + cDataFec + "' "
cQuery += "     AND ZI.ZI_DOCEMPR = DCF.DCF_DOCTO "
cQuery += "     AND ZI.ZI_SEQD3E  = DCF.DCF_NUMSEQ"
cQuery += "     AND ZI.D_E_L_E_T_ = ' '"

cQuery += " WHERE   DCF.DCF_FILIAL = '" + FwxFilial('DCF') + "' "
cQuery += "     AND DCF.DCF_ORIGEM = 'SD3'"
cQuery += "     AND DCF.DCF_STSERV IN ('0','1','2') " //0=Estornado;1=Nao Executado;2=Interrompido;3=Executado;4=Bloqueado"
cQuery += "     AND DCF.DCF_SERVIC = '" + _cServWMS + "'"
cQuery += "     AND DCF.DCF_LOCAL  = 'PRD'"
cQuery += "     AND DCF.DCF_DATA   > '" + cDataFec + "'"
cQuery += "     AND DCF.D_E_L_E_T_ = ' '"
cQuery += " ORDER by DCF_DOCTO,DCF_ID"

Return cQuery


