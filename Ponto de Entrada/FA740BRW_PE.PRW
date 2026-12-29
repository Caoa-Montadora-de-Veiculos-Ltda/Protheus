#Include "Totvs.ch"
#Include "Prtopdef.ch"
#Include "Tbiconn.ch"


/*/{Protheus.doc} FA740BRW
    O ponto de entrada FA740BRW foi desenvolvido para adicionar itens no menu da mBrowse. 
    Retorna array com os novas opcoes e manda como parametro o array com as opcoes padrao.
@type function
@version  
@author Ronaldo Dantas
@since 09/05/2025
@history 27/01/2026 ,Plinio Ribeiro ,Acesso as rotinas do Reembolso (GAP516)
@history 02/02/2026 ,Plinio Ribeiro ,Acesso a rotina Compensacao em Massa (GAP299)
@history 05/10/2026 ,Plinio Ribeiro ,Acesso as rotinas da Transferência de Créditos (GAP230)
@history 03/12/2026 ,Joni (TOTVS) ,Chamado 001027 (ID248/MIT044): Transferência de Aprovador e Histórico de Transferências (fonte F0124801)
@history 09/12/2026 ,Joni (TOTVS) ,Chamado 001054 (MIT031 TSC, cenário 246): Específicos CAOA > Transf. Saldos entre Carteiras, com FS_TSCATV ligado
@return aBotao array com o botao novo 
/*/
User Function FA740BRW()

	Local aBotao    :=	{} As Array
	Local aBotPro   :=	{} As Array
	Local _lUsrCan  := RetCodUsr() $ AllTrim(SuperGetMv("CAOA_PRE1A",.F.,"002351|002311"))

	aAdd(aBotao	,	{"Boletos - CAOA"					,"U_GeraBol()"  , 0 , 3	})
	aAdd(aBotao	,  	{"Transf. NCC/RA - Compensação"		,"U_F0229910"	, 0 , 2	})
	aAdd(aBotao	,  	{"Estorno compensação de troca"		,"U_F0106510"	, 0 , 3 })

	aAdd(aBotPro, 	{"Bloq/Desbloq ou Outros Campos"	,"U_EVSCAMPO()"	, 0 , 3 })
	aAdd(aBotPro, 	{"Prorrogação ou Antecipação"   	,"U_EVSPRORR()"	, 0 , 3 })
	aAdd(aBotPro, 	{"Alteração de Carteira"		  	,"U_EVSCAMPO(5)", 0 , 3 })
	If _lUsrCan
    	aAdd(aBotPro,	{'Dt.Limite de Prorrog/Antecip',"U_ParProrr"	, 0 , 3 })
	EndIf

	aAdd(aBotao	, 	{"ALTERAÇÃO EM MASSA"				,aBotPro		, 0 , 0 })
	aAdd(aBotao	, 	{"*Audit Trail"	,"U_ZGENAUDIT('SE1',SE1->(RECNO()))", 0	, 2 })
	aAdd(aBotao	, 	{"Exc. tít. Borderô"				,"U_F0141301()"	, 0	, 2 })

	//PCCRFO - 27/01/2026 - Reembolso (GAP516)
	aBotPro	:= 	{	{"Geração Reembolso"				,"U_F0251610()"	, 0 , 2 },	;
					{"Estorno Reembolso"				,"U_F0251620()"	, 0 , 2 },	;
					{"Rastreabilidade"					,"U_F0251630()"	, 0 , 2 }	}
	aAdd(aBotao	,	{"Reembolso"						,aBotPro		, 0 , 0 }	)

	//PCCRFO - 05/10/2026 - Transferencia de creditos (GAP230)
	aBotPro	:= 	{	{"Transferência de créditos"		,"U_F0123001()"	, 0 , 2 },	;
					{"Estorno de transferência"			,"U_F0123002()"	, 0 , 2 }	}
	aAdd(aBotao	,	{"Créditos entre Clientes"			,aBotPro		, 0 , 0 }	)

	aAdd(aBotao	,	{'Remover Filtro Avançado'			,"U_F0261201()"	, 0 , 2	})

	//Chamado 001027 (MIT044): transferência pontual de aprovador do WF de títulos manuais
	aAdd(aBotao	,	{"Transferência de Aprovador"		,"U_F0124801('SE1',1)"	, 0 , 2	})
	aAdd(aBotao	,	{"Histórico de Transferências"	,"U_F0124801('SE1',2)"	, 0 , 2	})

	//Chamado 001054 (MIT031 TSC): Transferência de Saldos entre Carteiras, só com o parâmetro FS_TSCATV ligado
	If SuperGetMV("FS_TSCATV", .F., .F.)
		aBotPro	:= 	{	{"Transf. Saldos entre Carteiras"		,"U_F0192730('R')"	, 0 , 2 },	;
						{"Rastreabilidade / Cancelar baixa"		,"U_F0192735()"		, 0 , 2 }	}
		aAdd(aBotao	,	{"Específicos CAOA"					,aBotPro		, 0 , 0 }	)
	EndIf

Return(aBotao)

User Function GeraBol()

	Local cPerg		:= "CMVBOLVEI"

	If Pergunte(cPerg)
		U_RF01B062(/*xBanco*/MV_PAR02,/*xAgencia*/MV_PAR03,/*xConta*/MV_PAR04,/*xSubCt*/MV_PAR01,/*lSetup*/,/*cNotIni*/,/*cNotFim*/,/*cSerie*/,SE1->(E1_FILIAL+E1_PREFIXO+E1_NUM))
	EndIf

Return


/*/{Protheus.doc} F0106510
    Rotina que faz o estorno da compensacao da troca
@type function
@version  
@author Ronaldo Dantas
@since 09/05/2025
@return nil
/*/
User Function F0106510()

	//Declarando variaveis
	Local cCliForn  As Character
	Local cLoja     As Character
	Local cPref     As Character
	Local cNumPag   As Character
	Local cParc     As Character
	Local cTipo     As Character
	Local cFilTit   As Character
	Local cTabSe2   As Character
	Local cMsgErro  As Character
	Local aAutoCab  As Array
	Local aAreaSE2  As Array
	Local aAreaZ02  As Array
	Local aLogErr   As Array
	Local aLogErr2  As Array

	Private lMsHelpAuto := .T.
	Private lMsErroAuto := .F.

	//Atribuindo valores nas variaveis
	cCliForn    := ""
	cLoja       := ""
	cPref       := ""
	cNumPag     := ""
	cParc       := ""
	cTipo       := ""
	cRet        := ""
	cMsgErro    := ""
	cFilTit     := ""
	aAutoCab    := {}
	aAreaSE2    := SE2->(FWGetArea())
	aAreaZ02    := Z02->(FWGetArea())
	cTabSe2     := GetNextAlias()
	//Montando a consulta
	BeginSql Alias cTabSe2
        SELECT SE2.R_E_C_N_O_ as RECNOSE2, E2_FILIAL, E2_XPLACA, E2_PREFIXO, E2_TIPO, E2_NUM, E2_PARCELA,  
               E2_TIPO, E2_FORNECE, E2_LOJA, E2_NOMFOR, E2_VALOR, E2_EMISSAO,   
               SE1.R_E_C_N_O_ as RECNOSE1, E1_FILIAL, E1_XPLACA, E1_PREFIXO, E1_TIPO, E1_NUM, E1_PARCELA,   
               E1_TIPO, E1_CLIENTE, E1_LOJA, E1_NOMCLI, E1_VALOR, E1_EMISSAO, E5_MOTBX  
        FROM %Table:SE2% SE2 
        INNER JOIN %Table:SE1% SE1  
                ON SE1.E1_FILIAL   = SE2.E2_FILIAL     
                AND SE1.E1_VALOR   = SE2.E2_VALOR    
                AND SE1.E1_XPLACA  = SE2.E2_XPLACA    
                AND SE1.%NotDel%  
        LEFT JOIN %Table:SE5% SE5 
                ON SE5.E5_FILIAL   = SE2.E2_FILIAL  
                AND SE5.E5_PREFIXO = SE2.E2_PREFIXO  
                AND SE5.E5_NUMERO  = SE2.E2_NUM  
                AND SE5.E5_TIPO    = SE2.E2_TIPO  
                AND SE5.E5_FORNECE = SE2.E2_FORNECE  
                AND SE5.E5_LOJA    = SE2.E2_LOJA  
                AND SE5.E5_NUMERO  = SE2.E2_NUM  
                AND SE5.E5_IDENTEE <> ' '  
                AND SE5.E5_MOTBX   = 'CEC'  
                AND SE5.%NotDel% 
        WHERE SE2.E2_XPLACA <> ' ' 
		   AND SE2.E2_BAIXA <> ' '	
           AND SE2.%NotDel%
	EndSql

	If (cTabSe2)->(!EOF())

		//Monta o posicionamento do titulo a pagar
		cFilTit     := (cTabSe2)->E2_FILIAL
		cCliForn    := (cTabSe2)->E2_FORNECE
		cLoja       := (cTabSe2)->E2_LOJA
		cPref       := (cTabSe2)->E2_PREFIXO
		cNumPag     := (cTabSe2)->E2_NUM
		cParc       := (cTabSe2)->E2_PARCELA
		cTipo       := (cTabSe2)->E2_TIPO

	EndIf

	(cTabSe2)->(DbCloseArea())

	If !Empty(cFilTit)
		SE2->(dbSetOrder(1))//E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA
		//Necessario posicionar em um registro da SE2 de um ti­tulo que esteja envolvido na compensacao
		//Nao necessario posicionar em todos os ti­tulos envolvidos

		SE2->(Dbseek(cFilTit + cPref + cNumPag + cParc + cTipo + cCliForn + cLoja))

		//Execauto de estorno da compensacao
		MSExecAuto({|x,y,z| Fina450(x,y,z)}, nil , aAutoCab , 5 )

		If !lMsErroAuto
			Z02->(DBSetOrder(1)) //Z02_FILSE2+Z02_FORNEC+Z02_LOJAF+Z02_DOCSE2
			If Z02->(DBSeek(cFilTit+cCliForn+cLoja+cNumPag))
				Conout("Compensação estornada com sucesso! "+ CRLF;
					+'Filial:    ' + Z02->Z02_FILSE1 + CRLF;
					+'Prefixo:   ' + Z02->Z02_PRESE1  + CRLF;
					+'Documento: ' + Z02->Z02_DOCSE1  + CRLF;
					+'Tipo:      ' + Z02->Z02_TIPSE1 + CRLF;
					+'Cliente:   ' + Z02->Z02_CLIENTE + CRLF;
					+'Loja Cli:  ' + Z02->Z02_LOJAC   + CRLF)
				confirmsx8()

				cRet:= '02' //Aguardando Compensacao

				Z02->(RecLock('Z02', .F.))
				Z02->Z02_STATUS := cRet
				Z02->(MsUnlock())
			EndIf
		Else
			aLogErr  := GetAutoGRLog()
			aLogErr2 := TrataErro( aLogErr ) //Trata log a partir do erro do execauto
			cMsgErro := aLogErr2[1]

			Z02->(DBSetOrder(1)) //Z02_FILSE2+Z02_FORNEC+Z02_LOJAF+Z02_DOCSE2
			If Z02->(DBSeek(cFilTit+cCliForn+cLoja+cNumPag))
				Conout("Erro no estorno da compensação!"+ CRLF;
					+'Filial:    ' + Z02->Z02_FILSE1 + CRLF;
					+'Prefixo:   ' + Z02->Z02_PRESE1  + CRLF;
					+'Documento: ' + Z02->Z02_DOCSE1  + CRLF;
					+'Tipo:      ' + Z02->Z02_TIPSE1 + CRLF;
					+'Cliente:   ' + Z02->Z02_CLIENTE + CRLF;
					+'Loja Cli:  ' + Z02->Z02_LOJAC   + CRLF)

				cRet:= '01' //Compensado

				Z02->(RecLock('Z02', .F.))
				Z02->Z02_STATUS := cRet
				Z02->Z02_OBSAUT := cMsgErro
				Z02->(MsUnlock())

				Rollbacksx8()
			EndIf
		EndIf
	EndIf

	FWRestArea(aAreaSE2)
	FWRestArea(aAreaZ02)

Return


/*/{Protheus.doc} TrataErro
    Rotina que faz a tratativa do erro no log
@type function 
@author Ronaldo Dantas
@since 09/05/2025
@return aRet array com o erro formatado
/*/
Static Function TrataErro( aErr )
	//Declarando variaveis
	Local lHelp   as logical
	Local lTabela as logical
	Local cLinha  as character
	Local aRet    as array
	Local nI      as numeric

	Default aErr:= {}

	//Atribuindo valores nas variaveis
	lHelp   := .F.
	lTabela := .F.
	cLinha  := ""
	aRet    := {}
	nI      := 0

	//Percorre a variavel que contem o erro
	For nI := 1 to LEN( aErr)
		cLinha  := UPPER( aErr[nI] )
		cLinha  := STRTRAN( cLinha,CHR(13), " " )
		cLinha  := STRTRAN( cLinha,CHR(10), " " )

		If SUBS( cLinha, 1, 4 ) $ 'HELP;AJUD'
			lHelp := .T.
		EndIf

		If SUBS( cLinha, 1, 6 ) == 'TABELA'
			lHelp   := .F.
			lTabela := .T.
		EndIf

		If  lHelp .or. ( lTabela .AND. '< -- INVALIDO' $  cLinha )
			aAdd( aRet,  cLinha )
		EndIf
	Next

	If Empty(aRet)
		aAdd( aRet,  "Indeterminado - " + Procname() )
	EndIf

Return aRet
