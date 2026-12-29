#INCLUDE "TOTVS.CH"
#INCLUDE "TBICONN.CH"


/*/{Protheus.doc} F0121101
Customizacao 01 - Job (Schedule) de baixa automatica dos titulos de
    impostos gerados automaticamente pelo processo de retencao no
    Contas a Pagar (SE2).
@type function
@version  1.0
@author Odair Junior
@since 8/3/2026
/*/
User Function F0121101(_aParam)

	Local _cEmpresa as Character
	Local _cFilial  as Character
	Local _lAbre    as Logical
	Local _lJob     as Logical
	Local _lRet     as Logical
	Local _nPos     as Numeric
	Local bErrBlq   as CodeBlock

	Private cErroRot := ""

	Default _aParam     := {"01","2010022001"}

	_cEmpresa := ""
	_cFilial  := ""
	_lAbre    := .F.
	_lJob     := Select('SX2') == 0
	_lRet     := .F.
	_nPos     := 0
	bErrBlq   := ErrorBlock( {|e| CtlErrEx(e)})

	Begin Sequence

		//sendo job testar parametros
		If _lJob
			If ValType(_aParam) == "A"
				_cEmpresa 	:=  _aParam[1]
				_cFilial 	:=  _aParam[2]
				RpcClearEnv()
				//RpcSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963
				Prepare Environment Empresa _cEmpresa Filial _cFilial Modulo "FIN"
				_lAbre		:= .T.
			ElseIf Type("cFilAnt") <> "C"
				_cEmpresa	:=	"01"
				_cFilial	:=  "2010022001"
				RpcClearEnv()
				//RpcSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963
				Prepare Environment Empresa _cEmpresa Filial _cFilial Modulo "FIN"
				_lAbre		:= .T.
			EndIf
		EndIF

		If !LockByName("F0121101",.T.,.T.)
			//tentar locar por 10 segundos caso não consiga não prosseguir
			_lRet := .F.
			For _nPos := 1 To 10
				Sleep( 1000 ) // Para o processamento por 1 segundo
				If LockByName("F0121101",.T.,.T.)
					_lRet := .T.
					Exit
				EndIf
			Next

			If !_lRet
				Break
			EndIf
		EndIf

		F0121101PROC()

		UnLockByName("F0121101",.T.,.T.)

	End Sequence


	If !Empty(cErroRot)
		FWMonitorMsg("F0121101 - " + cErroRot)
		FwLogMsg("FATAL",,"F0121101","F0121101","","",cErroRot,0,0,{})
	EndIf


	If  _lAbre
		Reset Environment
	Endif

Return Nil


/*/{Protheus.doc} F0121101PROC
Processa Job Baixa CP - Titulos com Retencao de Impostos
@type function
@version 1.0 
@author Odair Junior
@since 8/3/2026
/*/
Static Function F0121101PROC()
	Local aArea      as Array
	Local aAutoBx    as Array
	Local aLogErro   as Array
	Local cAliasTMP  as Character
	Local cHist      as Character
	Local cMotBaixa  as Character
	Local cQuery     as Character
	Local cTpPagto   as Character
	Local cMsgLog    as Character
	Local nAux       as Numeric
	Local nValBx     as Numeric

	Private lMsErroAuto 	as Logical
	Private lAutoErrNoFile  as Logical
	Private lMsHelpAuto 	as Logical

	aArea      := FwGetArea()
	cAliasTMP  := GetNextAlias()
	cQuery     := ""
	cMotBaixa  := ""
	cTpPagto   := ""
	cHist      := "Baixa automatica de retencao"
	nValBx     := 0
	nAux       := 0
	cMsgLog    := ""
	aAutoBx    := {}
	aLogErro   := {}

	cMotBaixa  := AllTrim(SuperGetMv("FS_C012111", .F., "DAC"))
	cTpPagto   := AllTrim(SuperGetMv("FS_C012112", .F., "TX,ISS,IRRF,CSLL,PIS,COFINS"))

	cQuery := " SELECT SE2.E2_PREFIXO, SE2.E2_NUM, SE2.E2_PARCELA, SE2.E2_TIPO, SE2.R_E_C_N_O_ RECNO " + CRLF
	cQuery += "   FROM " + RetSqlName("SE2") + " SE2 (NOLOCK)" + CRLF
	cQuery += "  WHERE SE2.D_E_L_E_T_ = ' ' " + CRLF
	cQuery += "    AND SE2.E2_FILIAL  = '" + xFilial("SE2") + "' " + CRLF
	cQuery += "    AND SE2.E2_TITPAI <> '' " + CRLF
	cQuery += "    AND SE2.E2_FLUXO   = 'N' " + CRLF   // sinalizado pela regra de geracao (FA050FIN -> U_F0121102)
	cQuery += "    AND SE2.E2_SALDO  <> 0 " + CRLF     // titulo em aberto
	If !Empty(cTpPagto)
		cQuery += "    AND SE2.E2_TIPO IN "+ FormatIn(cTpPagto, ",")
	EndIf

	cQuery := ChangeQuery(cQuery)
	cAliasTMP := MPSysOpenQuery(cQuery)

	DbSelectArea(cAliasTMP)
	(cAliasTMP)->(dbGoTop())

	While (cAliasTMP)->(!Eof() .and. !Bof())
		DbSelectArea("SE2")
		SE2->(DbSetOrder(1))
		SE2->(DbGoTo((cAliasTMP)->RECNO))
		//Seta a filial de Acordo com a Filial do Título
		If SE2->E2_FILORIG != cFilAnt
			cFilAnt := SE2->E2_FILORIG
			cNumEmp := cEmpAnt + cFilAnt
			OpenFile(cNumEmp)
		Endif
		// nValBx := SE2->E2_SALDO
		// nValBx := Round(SE2->(E2_VALOR-E2_PIS-E2_CSLL-E2_COFINS),2)

		aAutoBx := { {"E2_PREFIXO"  ,SE2->E2_PREFIXO         ,Nil    },;
					 {"E2_NUM"      ,SE2->E2_NUM             ,Nil    },;
					 {"E2_PARCELA"  ,SE2->E2_PARCELA         ,Nil    },;
					 {"E2_TIPO"     ,SE2->E2_TIPO            ,Nil    },;
					 {"AUTMOTBX"    ,cMotBaixa               ,Nil    },;
					 {"AUTDTBAIXA"  ,Date()                  ,Nil    },;
					 {"AUTDTCREDITO",dDataBase			     ,nil	 },;
					 {"AUTHIST"     ,cHist                   ,Nil    } }

		aAutoBx := FwVetByDic(aAutoBx, "SE2")

		AcessaPerg("FINA080", .F.)

		lMsErroAuto 	:= .F.
		lAutoErrNoFile  := .T.
		lMsHelpAuto 	:= .T.

		MSExecAuto({|x,y| FINA080(x,y)},aAutoBx,3)

		If lMsErroAuto

			cMsgLog += "[ Baixa automatica - ERRO EXECAUTO ] - " + AllTrim((cAliasTMP)->E2_PREFIXO) + "/" + AllTrim((cAliasTMP)->E2_NUM) + ;
				 "/" + AllTrim((cAliasTMP)->E2_PARCELA) + CRLF
			aLogErro := GetAutoGRLog()
			For nAux := 1 To Len(aLogErro)
				cMsgLog += Alltrim(aLogErro[nAux]) + CRLF
			Next
		EndIf
		(cAliasTMP)->(dbSkip())
	EndDo

	(cAliasTMP)->(dbCloseArea())

	If !Empty(cMsgLog)
		FWMonitorMsg("F0121101PROC - " + cMsgLog)
		FwLogMsg("ERROR",,"F0121101PROC","F0121101PROC","","",cMsgLog,0,0,{})
	EndIf

	FwRestArea(aArea)

Return


/*/{Protheus.doc} CtlErrEx
Função responsavel pelo controle de exception e erros
@type function
@version 1.0 
@author Odair Junior
@since 8/3/2026
/*/
Static Function CtlErrEx(oErroArq)
	Local nI := 2

	If oErroArq:GenCode > 0
		cErroRot += '(' + Alltrim(Str(oErroArq:GenCode)) + ') : ' + AllTrim(oErroArq:Description) + " | "
	EndIf
	Do While (!Empty(ProcName(nI)))
		cErroRot += Trim(ProcName(nI)) + "(" + Alltrim(Str(ProcLine(nI))) + ") | "
		nI++
	EndDo
	If Intransact()
		cErroRot += "Transacao desarmada | "
		Disarmtransaction()
	EndIf
	BREAK

Return Nil
