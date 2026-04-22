#include "TOTVS.CH"
#include "parmtype.ch"
#include "tbiconn.ch"
#include "fileio.ch"
#include "topconn.ch"

Static cSEMAFORO := "ZJOBSAP01_"

/*/{Protheus.doc} ZJOBSAP01(aParam)
<<<<<<< Updated upstream
Rotina de Prepara as Threads para Integração do SAP
@type  Function
@author Reinaldo Rabelo 
@since  00/00/0000
@version 1.0
u_ZJOBSAP01({{<cEmpresa>,<cFilial>,<cTabela>}})
cEmpresa -- Empresa cadastrada
cFilial  -- Filial que será executado
cTabela	 -- Tabelas que será integrada, se ficar vazio integrará todas as Tabelas
			Tabelas validas 
			SA1, SA2, CT2, SE1, SE2, SF1, SF2
u_ZJOBSAP01({{"01","2010022001","SA2"}})
/*/
User Function ZJOBSAP01(aParam)
=======
<<<<<<< Updated upstream
    Rotina de Prepara as Threads para Integração do SAP
    @type  Function
    @author Reinaldo Rabelo 
    @since 
    @version 1.0
  	u_ZJOBSAP01({{<cEmpresa>,<cFilial>,<cTabela>}})
	cEmpresa -- Empresa cadastrada
	cFilial  -- Filial que será executado
	cTabela	 -- Tabelas que será integrada, se ficar vazio integrará todas as Tabelas
				Tabelas validas 
				SA1, SA2, CT2, SE1, SE2, SF1, SF2
	u_ZJOBSAP01({{"01","2020012001",""}})
 /*/
//**************************************************************************************************//

User Function ZJOBSAP01(aParam)
Local cEmpJob := ""
Local cFilJob := ""
Local cTabela := ""
Private cAliasQry := ""
=======
Rotina de Prepara as Threads para Integração do SAP
@type  Function
@author Reinaldo Rabelo 
@since  00/00/0000
@version 1.0
u_ZJOBSAP01({{<cEmpresa>,<cFilial>,<cTabela>}})
cEmpresa -- Empresa cadastrada
cFilial  -- Filial que será executado
cTabela	 -- Tabelas que será integrada, se ficar vazio integrará todas as Tabelas
			Tabelas validas 
			SA1, SA2, CT2, SE1, SE2, SF1, SF2
u_ZJOBSAP01({{"01","2010022001","SA2"}})
/*/
User Function ZJOBSAP01(aParam as array)
>>>>>>> Stashed changes
>>>>>>> Stashed changes

	Local   cEmpJob   := ""
	Local   cFilJob   := ""
	Local   cTabela   := ""
	Local   nLimTenta := 0
	Local   nLimIPC   := 0

	Private cAliasQry := ""

	Default aParam    := {{"01","2010022001",""}}

	cEmpJob := aParam[1][1]
	cFilJob := aParam[1][2]
	cTabela := aParam[1][3]

	ConOut(Replicate("*",80))
	ConOut("[ZJOBSAP01] Iniciando Job:" + DTOC(Date()) + " - " + TIME())
<<<<<<< Updated upstream

	If !FWFilExist(cEmpJob , cFilJob)
		Conout("[ZJOBSAP01] Filial(" + cFilJob + ") e grupo de empresa(" + cEmpJob + ") nao existe : " + DTOC(Date()) + " - " + TIME() )
		RpcClearEnv()
		Return
	EndIf

=======
<<<<<<< Updated upstream
=======

>>>>>>> Stashed changes
>>>>>>> Stashed changes
	RpcSetType(3)
	If !RpcSetEnv(cEmpJob , cFilJob)
		Conout("[ZJOBSAP01] Erro na abertura da filial(" + cFilJob + ") e grupo de empresa(" + cEmpJob + ") : " + DTOC(Date()) + " - " + TIME() )
		RpcClearEnv()
		Return
	EndIf

	If Empty(cFilAnt)
		Conout("[ZJOBSAP01] Erro na conexão : " + DTOC(Date()) + " - " + TIME() )
		RpcClearEnv()
		Return
	Else
    	Conout("[ZJOBSAP01] Conexao realizada com sucesso : " + DTOC(Date()) + " - " + TIME() )
	EndIf
	
    cSEMAFORO += cEmpAnt 
	cAliasQry := GetNextAlias()
	nLimTenta := SuperGetMV("CAOASAP01E", , 10)  // qtde de tentativas para acessar o semaforo
	nLimIPC   := SuperGetMV("CAOASAP01F", , 10)  // qtde de threads para o semaforo
    
    fQuery(cTabela)
    
    while (cAliasQry)->(!EOF())
		lProc  := .T.
		nTenta := 0

		While .T.
			If nTenta >= nLimTenta
				lProc := .F.
				Exit
			EndIf

			nQtdIPC := IPCCount(cSEMAFORO)

			If nQtdIPC < nLimIPC
				Exit
			EndIf

			nTenta++
		End

		If lProc
        	fProcJobSap()
		EndIf

        (cAliasQry)->(DbSkip())
    End

    If Select(cAliasQry) <> 0
		(cAliasQry)->(DbCloseArea())
		Ferase(cAliasQry + GetDBExtension())
	Endif

	ConOut("[ZJOBSAP01] Finalizando Job:" + DTOC(Date()) + " - " + TIME())
	ConOut(Replicate("*",80))

Return

//**************************************************************************************************//
/*
 * Funcao que sera chamada na finalizacao de cada thread do Job
 */
//**************************************************************************************************//

Static Function fQuery(cTabela)

	Local cQry       := ""
	Local nDiasErro	 := SuperGetMv("CAOASAP01C", , 3)  // qtde de dias para reprocessar registros com status de erro
	Local nDiasAguar := SuperGetMv("CAOASAP01D", , 3)  // qtde de dias para reprocessar registros com status de aguardando

	Default cTabela  := " "

	//para Previnir que tenha registros Agaurdando Retorno do SAP com o IDSAP Preenchido, pois se tem IDSAP j? esta OK
	cQry := " Select COUNT(Z7_XIDSAP) as Z7TOTAL  "
	cQry += " from " + RetSqlName("SZ7") + " "
	cQry += " where Z7_XSTATUS = 'A' "
	cQry += "     AND Z7_XIDSAP  not in (' ','0') "
	cQry += "     AND D_E_L_E_T_ = ' ' "

	dbUseArea(.T., "TOPCONN", TCGenQry(,,cQry), cAliasQry, .F., .T.)
	
	If (cAliasQry)->(!EOF()) .AND. (cAliasQry)->Z7TOTAL > 0
		
		cQry := " UPDATE " + RetSqlName("SZ7") + " set Z7_XSTATUS = 'O' "
		cQry += " WHERE   Z7_XSTATUS = 'A' "
		cQry += "     AND D_E_L_E_T_ = ' ' "
		cQry += "     AND Z7_XIDSAP  NOT IN (' ','0') "
				
		nRetUpd:= TcSqlExec(cQry)
		if nRetUpd < 0
			Conout("Error: " + cQry)
		endif
	EndiF

	If Select(cAliasQry) <> 0
		(cAliasQry)->(DbCloseArea())
		Ferase(cAliasQry + GetDBExtension())
	Endif

    cQry := 	   " SELECT "
	cQry += CRLF + " 	* FROM ( "
	cQry += CRLF + " 		SELECT  "
	cQry += CRLF + " 			SZ7.Z7_FILIAL "
	cQry += CRLF + " 			,SZ7.Z7_XLOTE "
	cQry += CRLF + " 			,SZ7.Z7_XSEQUEN "
	cQry += CRLF + " 			,SZ7.Z7_XTABELA "
	cQry += CRLF + " 			,SZ7.Z7_OPERACA "
	cQry += CRLF + " 			,SZ7.Z7_XINDICE "
	cQry += CRLF + " 			,SZ7.Z7_XCHAVE "
	cQry += CRLF + " 			,SZ7.Z7_XSTATUS "
	cQry += CRLF + " 			,SZ7.Z7_XOPEPRO "
	cQry += CRLF + " 			,SZ7.Z7_XOPESAP "
	cQry += CRLF + " 			,SZ7.Z7_XIDSAP "
	cQry += CRLF + " 			,SZ7.Z7_ORIGEM "
	cQry += CRLF + " 			,SZ7.Z7_DOCORI "
	cQry += CRLF + " 			,SZ7.Z7_SERORI "
	cQry += CRLF + " 			,SZ7.Z7_CLIFOR "
	cQry += CRLF + " 			,SZ7.Z7_LOJA "
	cQry += CRLF + " 			,SZ7.Z7_XDTINC "
	cQry += CRLF + "			,SZ7.Z7_TIPONF "
	cQry += CRLF + "			,SZ7.Z7_LOTEINC "
	cQry += CRLF + " 			,CASE WHEN SZ7.Z7_XSTATUS = 'E' THEN 'E' ELSE ' ' END AS STATUS "
	cQry += CRLF + " 			,SZ7.R_E_C_N_O_ SZ7_RECNO  "
	cQry += CRLF + " 		from " + RetSqlName("SZ7") + " SZ7  "
	cQry += CRLF + " 			WHERE   SZ7.Z7_XSTATUS in ('P','E') "
	cQry += CRLF + " 				AND SZ7.Z7_FILIAL  = '" + FwxFilial("SZ7")             + "' "
	cQry += CRLF + " 				AND SZ7.Z7_XDTINC >= '" + DToS(dDataBase - nDiasAguar) + "'  "
	
	if !Empty(cTabela)
		cQry += CRLF + " 			AND SZ7.Z7_XTABELA = '" + cTabela + "' "
	EndIf
	
	cQry += CRLF + " 				AND SZ7.D_E_L_E_T_ = ' ' "
	cQry += CRLF + " ) TDD "
	cQry += CRLF + " 	WHERE STATUS = ' ' OR (STATUS = 'E' AND  Z7_XDTINC >= '" + DToS(dDataBase - nDiasErro) + "' ) "
	cQry += CRLF + " ORDER BY STATUS, SZ7_RECNO "

	cQry := ChangeQuery(cQry)
	MPSysOpenQuery(cQry, cAliasQry)

	DbSelectArea(cAliasQry)
	(cAliasQry)->(DbGotop())
Return

//**************************************************************************************************//
/*
 * Funcao que sera chamada na finalizacao de cada thread do Job
 */
//**************************************************************************************************//

Static FUNCTION fProcJobSap()

	Local _aRet 		:= {}
	Local _aMsg 		:= {}
	Local nTenta 		:= 0
	Local _nProcessados	:= 0
	Local _nLidos		:= 0
	Local _cDataIni 	:= DtoC(Date())
	Local _cHoraIni		:= Time()
	Local _cDataFim		:= ""
	Local _cHoraFim		:= ""
	Local _cTabela      := ""
	Local _cMsg         := ""
	Local _nPos         := 0
	Local nLimTenta     := SuperGetMV("CAOASAP01E", , 10)  // qtde de tentativas para acessar o semaforo

	JobStatus('1')
	_nProcessados	:= 0
	_nLidos			:= 0
	_aMsg			:= {}	
	_nRecNo         := (cAliasQry)->SZ7_RECNO
    _cTabela        := GetTabela( (cAliasQry)->Z7_XTABELA )
    _nProcessados++

    Conout("Analisando processamento da tabela SZ7..." + _cTabela)  
    Conout("Analisando  processamento da tabela " + cValtochar(_nProcessados) + " ...")  
	Conout("Processando RecNo da tabela " + cValtochar(_nRecNo) + "...")  
	
    _cEmpresa := cEmpAnt
    _cFilial  := cFilAnt
	
	While !IPCGo(cSEMAFORO, _cTabela, _cEmpresa, _cFilial, _nRecNo)
		
		ConOut('Tentativa..... ' + cValtochar(nTenta))

		Sleep(1500)
		nTenta++

		If nTenta >= nLimTenta
			_aMsg += "[ZJOBSAP01] - Erro ao acessar o semaforo (limite de tentativas excedido) para tabela " + _cTabela + " empresa " + _cEmpresa + " filial " + _cFilial + " recno " + cValtochar(_nRecNo)
			Exit
		EndIf
	End
	
	_aRet := JobInfo()
	
	//Finalizo o tempo
 	_cDataFim := DtoC(Date())
	_cHoraFim := Time()
	_cMsg	  := "Processo finalizado Inicio "+ _cDataIni +" as "+ _cHoraIni +" termino "+ _cDataFim +" as "+ _cHoraFim + CRLF + ;
			     "Lidos 			: "+StrZero(_nLidos,8)			+ CRLF+ ;
				 "Processados 	: "+StrZero(_nProcessados,8)	+ CRLF 

	If Len(_aMsg ) > 0
		_cMsg += "Erros : "+ CRLF
		For _nPos := 1 To Len(_aMsg)
			_cMsg := _aMsg [_nPos]+ CRLF
		Next	
	Endif 

	Sleep(2000)

	ConOut(_cMsg)

Return .T.

//**************************************************************************************************//
/*
 * Funcao que sera chamada na finalizacao de cada thread do Job
 */
//**************************************************************************************************//

User Function fProcTab(_cTabela, _cEmpresa, _cFilial, _nRecNo )

	Local   _cGrpMot  := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
	Local   _cGrpPec  := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001"))

	Default _cTabela  := ""
	Default _cEmpresa := '01'
	Default _cFilial  := '2010022001'
	Default _nRecNo   := 0

	If ( AllTrim(FWCodFil()) $ _cGrpMot ) //ANAPOLIS  GAP474
		Do Case
			Case _cTabela  == "SA2"
				U_CMVSAP01( { { _cEmpresa ,_cFilial, _nRecNo } } )
			Case _cTabela  == "SA1"
				U_CMVSAP02( { { _cEmpresa ,_cFilial, _nRecNo }} )
			Case _cTabela  == "CT2"
				U_CMVSAP08( { { _cEmpresa ,_cFilial, _nRecNo } } )
			Case _cTabela  == "SE2A"
				U_CMVSAP03( { { _cEmpresa ,_cFilial, _nRecNo } } )
			Case _cTabela  == "SE2B"
				U_CMVSAP13( { { _cEmpresa ,_cFilial, _nRecNo } } )
				U_CMVSAP03( { { _cEmpresa ,_cFilial, _nRecNo } } )
			Case _cTabela  == "SE1A"
				U_CMVSAP12( { { _cEmpresa ,_cFilial, _nRecNo } } )
			Case _cTabela  == "SE1B"
				U_CMVSAP17( { { _cEmpresa ,_cFilial, _nRecNo } } )
		EndCase
	ElseIf ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA GAP474
		Do Case
			Case _cTabela     == "SA2"
				U_ZSAPF001( { { _cEmpresa ,_cFilial, _nRecNo } } )
			Case _cTabela  == "SA1"
				U_ZSAPF002( { { _cEmpresa ,_cFilial, _nRecNo } } )
			Case _cTabela  == "CT2"
				U_ZSAPF008( { { _cEmpresa ,_cFilial, _nRecNo } } )
			Case _cTabela  == "SE2A"
				U_ZSAPF003( { { _cEmpresa ,_cFilial, _nRecNo } } )
			Case _cTabela  == "SE2B"
				U_ZSAPF013( { { _cEmpresa ,_cFilial, _nRecNo } } )
				U_ZSAPF003( { { _cEmpresa ,_cFilial, _nRecNo } } )
			Case _cTabela  == "SE1A"
				U_ZSAPF012( { { _cEmpresa ,_cFilial, _nRecNo } } )
			Case _cTabela  == "SE1B"
				U_ZSAPF017( { { _cEmpresa ,_cFilial, _nRecNo } } )
		EndCase

	EndIf

Return(.T.)

//**************************************************************************************************//
/*
 * Funcao que sera chamada na ativacao de cada thread do Job
 */
//**************************************************************************************************//

User Function fJobStart(xEmp)
	
	Local aEmp := STRTOKARR(xEmp,';')

	If !RpcSetEnv(aEmp[1], aEmp[2])
		Conout("[ZJOBSAP01] Erro na abertura da filial(" + aEmp[2] + ") e grupo de empresa(" + aEmp[1] + ") : " + DTOC(dDATABASE) + " - " + TIME() )
		RpcClearEnv()
		Return .F.
	EndIf

Return .T.

//**************************************************************************************************//
/*
 * Funcao que sera chamada na finalizacao de cada thread do Job
 */
//**************************************************************************************************//
User Function fJobExit()
	
	Local cIDThread := cValToChar(ThreadID())

	FWMonitorMsg("Thread: " + cIDThread + " | Finalizando ambiente.")

Return .T.

//**************************************************************************************************//
/*
 * Funcao que sera chamada na finalizacao de cada thread do Job
 */
//**************************************************************************************************//
Static Function JobStatus(cStatus)

	Local   cEnv    := GetEnvServer()
	
	Default cStatus := "0"
	
	IF cStatus == "1"
		ManualJob(	cSEMAFORO,;           // Nome do indentificador do job
					cEnv,;                // Ambiente em que as threads serao criadas.*/
					"IPC",;               // Tipo do job. Mantenha como Ipc*/
					"U_fJobStart",;       // Funcao que ser? chamada quando uma nova thread subir*/
					"U_fProctab",;        // Funcao que ser? chamada toda vez que vc mandar um ipcgo para ela*/
					"U_fJobExit",;        // Funcao que ser? invocada quando a thread cair pelo timeout dela*/
					cEmpAnt+';'+cFilAnt,; // N?o alterar. ? o SessionKey*/
					60,;                 // Tempo em segundos que a thread ser? reavaliada e ir? cair.*/
					10,;	                  // Minimo de threads inicias. Vamos deixar 0 para que quando cair por timeout ele acabe*/
					30,;                  // Maximo de threads que ele vai subir*/
					10,;                   // Maximo de threads livres
					1,;                  // Incremento de threads livres
					300)
	ELSEif cStatus > 1
		ManualJob(	cSEMAFORO,;           // Nome do indentificador do job
					cEnv,;                // Ambiente em que as threads serao criadas.*/
					"IPC",;               // Tipo do job. Mantenha como Ipc*/
					"U_fJobStart",;       // Funcao que ser? chamada quando uma nova thread subir*/
					"U_fProctab",;        // Funcao que ser? chamada toda vez que vc mandar um ipcgo para ela*/
					"U_fJobExit",;        // Funcao que ser? invocada quando a thread cair pelo timeout dela*/
					cEmpAnt+';'+cFilAnt,; // N?o alterar. ? o SessionKey*/
					600,;                 // Tempo em segundos que a thread ser? reavaliada e ir? cair.*/
					1,;	                  // Minimo de threads inicias. Vamos deixar 0 para que quando cair por timeout ele acabe*/
					1,;                   // Maximo de threads que ele vai subir*/
					1,;                   // Maximo de threads livres
					600)                  // Incremento de threads livres
	EndiF
Return .T.

//**************************************************************************************************//
/*
 * Verifica qual e a Tabela de origem para determinar a função que será chamada
 */
//**************************************************************************************************//
Static Function GetTabela(_cTabela )

	Local cTabela :=  ""

	Do Case
		Case _cTabela $ "SA2|SA1|CT2"
			cTabela := _cTabela
		
		Case _cTabela == "SE1
			cTabela  := "SE1B"
		
		Case _cTabela == "SE2"
			cTabela := "SE2B"
		
		Case  ( (cAliasQry)->Z7_XTABELA == 'SF1' .AND. !((cAliasQry)->Z7_TIPONF $ ('B|D'))) .OR.;
			( (cAliasQry)->Z7_XTABELA == 'SF2' .AND.  (cAliasQry)->Z7_TIPONF == 'D') 
			cTabela := "SE2A"
		
		Case  ( (cAliasQry)->Z7_XTABELA == 'SF2' .AND. !((cAliasQry)->Z7_TIPONF $ ('B|D'))) .OR.;
			( (cAliasQry)->Z7_XTABELA == 'SF1' .AND.  (cAliasQry)->Z7_TIPONF == 'D') 
			cTabela  := "SE1A"
	EndCase

Return cTabela
