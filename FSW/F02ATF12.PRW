#INCLUDE "Totvs.ch"

//Chamado 001005 (MIT031 - Transposicao de Ativo Fixo): produto do grupo VEIA (B1_GRUPO) classifica no Grupo de Bens 2300 - Veiculos
#DEFINE F02_PRDVEIA "VEIA"
#DEFINE F02_BEMVEIA "2300"

Static cErroRot := ""
/*/{Protheus.doc} F02ATF12
    Rotina chamada do PE AF240BUT - Classificacao automatica de ativos imobilizados
@type    user function
@Autor   FSW - SP
@since   21/04/2026
@version 12.1.2410
@return  Nil
@Historic  Filtro de filial adicionado na query de bens pendentes (N1_STATUS='0')
           01/07/2026 - Wanderley - Query buscava bens de todas as filiais sem
           restricao, causando falha no MSExecAuto (ATFA012/AF012AutRot) quando
           o bem pertencia a filial diferente da aberta via RpcSetEnv (cFilAnt).
           O DbSeek interno usa xFilial('SN1') da filial corrente e nao localizava
           o registro, gerando "Nao foram encontrados bens de acordo com os
           parametros informados". Corrigido restringindo a query a N1_FILIAL =
           cFilAnt. Necessario um agendamento (Schedule) por filial, cada um
           apontando cFilJob para a filial correspondente.
@Historic  Numeracao unica do codigo do bem (N1_CBASE) por Grupo do Bem
           27/07/2026 - Wanderley - A geracao do sequencial passou a ser unica
           em todas as filiais (antes reiniciava por filial, gerando codigos
           duplicados entre filiais). O proximo sequencial e obtido via consulta
           ao MAX do grupo, SEM filtro de N1_FILIAL. O parametro CMV_ATF001
           permite estender a unicidade a outras empresas (UNION), caso o grupo
           02 passe a usar ATF no futuro. Lock (LockByName) por Grupo do Bem
           serializa a alocacao entre o Schedule de uma filial e o botao manual
           de outra, evitando que duas execucoes concorrentes gerem o mesmo codigo.
@Historic  Chamado 000956 - 10/11/2026 - Odair Junior - Bem em Construcao
           (N1_SLBMCON) e Item do Bem em Construcao (N1_CDCONTR) passam a ser
           gravados somente quando o Tipo Ativo for "03" (antes: TES componente).
           A variavel do item contabil e zerada a cada bem, para nao levar o valor
           de um bem componente para os bens seguintes do mesmo processamento.
@Historic  Chamado 001005 - 24/11/2026 - Joni - MIT031 Transposicao de Ativo Fixo:
           produto com Grupo (B1_GRUPO) = "VEIA" classifica no Grupo de Bens 2300
           (Veiculos), mesmo com o B1_XGPBEM vazio ou diferente; demais produtos
           seguem pelo B1_XGPBEM. Repete Chapa = Sim e a replicacao do Centro de
           Custo, Item Contabil e Classe de Valor nos campos da SN3 continuam como
           estavam. Parametros opcionais cDocFil/cSerFil limitam a execucao a uma
           nota (mesmo uso do F0124501); sem eles, nada muda para o job e o botao.
@Historic  Chamado 001072 - 14/12/2026 - Joni - A classificacao nao grava mais
           Bem em Construcao (N1_SLBMCON) nem Item do Bem em Construcao
           (N1_CDCONTR); esses campos ficam para o Agrupamento de Bem em
           Construcao padrao.
@Historic  Chamado 001048 - 08/12/2026 - Joni - Data de classificacao (N1_DTCLASS) gravada com a
           data-base. O ATFA012 padrao so grava essa data quando o ATFA240 (Classificacao de Compras)
           esta na pilha de chamadas; no Schedule ele nao esta (o SetFunName nao muda a pilha) e o bem
           ficava classificado com a data em branco. Data ja preenchida nao e alterada.
@param     lOpenEnv, logical  , .T. = Schedule (J02ATF12), .F. = botao da Classificacao
@param     cDocFil , character, (opcional) so os bens da nota fiscal informada
@param     cSerFil , character, (opcional) serie da nota fiscal informada
/*/
User Function F02ATF12(lOpenEnv, cDocFil, cSerFil)
	//Declarando Variaveis
	Local aArea         As Array
	Local aParam        As Array
	Local aCab          As Array
	Local aItens        As Array
	Local aErro         As Array
	Local aCache        As Array
	Local aRecnoSN4     As Array
	Local nX            As Numeric
	Local nPos          As Numeric
	Local nTamCbase     As Numeric
	Local nTxBep        As Numeric
	Local lFlag         As Logical
	Local dIndDepr      As Date
	Local cFunAnt       As Character
	Local cGrupo        As Character
	Local cQuery        As Character
	Local cAlias        AS Character
	Local cProcess      As Character
	Local cChave        As Character
	Local cBase         As Character
	Local cN3cDep       As Character
	Local cN3dDep       As Character
	Local cFilSN1       As Character
	Local cLockNm       As Character
	Local cSlbmcom	  	As Character
	Local cGrpPrd       As Character
	Local nTamGrp       As Numeric
	Local nTenta        As Numeric
	Local lLocked       As Logical
	Local bErrBlq       As CodeBlock

	Default lOpenEnv := .F.
	Default cDocFil  := ""
	Default cSerFil  := ""

	Private lMsErroAuto     := .F.
	Private lMsHelpAuto     := .T.
	Private lAutoErrNoFile  := .T.

	Private cN3CCONTAB      As Character

	//Atribuindo valor nas variaveis
	aArea       := {SN1->(FWGetArea()),SN3->(FWGetArea()),SNG->(FWGetArea()),SB1->(FWGetArea()),SF4->(FWGetArea()),SN4->(FWGetArea()), SD1->(FWGetArea())}
	aParam      := {}
	aErro       := {}
	aCache      := {}
	dIndDepr    := RetDinDepr(dDataBase)
	cFunAnt     := FunName()
	cGrupo      := ""
	cQuery      := ""
	cProcess    := "|"
	cBase       := ""
	cN3cDep     := ""
	cN3dDep     := ""
	cSlbmcom	:= ""
	cGrpPrd     := ""
	nTxBep      := 0
	nTamCbase   := GetSx3Cache("N1_CBASE","X3_TAMANHO")
	nTamGrp     := GetSx3Cache("N1_GRUPO","X3_TAMANHO")
	cLockNm     := ""
	nTenta      := 0
	lLocked     := .F.
	cFilSN1     := FWxFilial("SN1")
	cAlias      := GetNextAlias()
	//Resetando acumulador de erros a cada chamada
	cErroRot    := ""
	lFlag       := .F.
	bErrBlq     := ErrorBlock( {|e| CtlErrEx(e)})

	//Tratativa para preenchimento do parametro F12 na classificacao do ativo
	If lOpenEnv
		SetFunName("ATFA240")
		SetMVValue("AFA240","MV_PAR01",2)
		SetMVValue("AFA240","MV_PAR02",1)
		SetMVValue("AFA240","MV_PAR03",2)
	EndIf

	//Query: ativos (SN1) com status pendente que possuem movimentos (SN3) e nota fiscal de entrada (SD1)
	cQuery += "SELECT DISTINCT N.N1_FILIAL,N.N1_GRUPO,N.N1_CBASE,N.N1_ITEM,N.N1_DESCRIC,N.N1_STATUS, " + Chr ( 13 ) + Chr ( 10 )
	cQuery += "D.D1_DOC,D.D1_SERIE,D.D1_TES,D.D1_CONTA,O.N3_FILIAL,O.N3_CBASE,O.N3_ITEM,O.N3_TIPO,O.N3_BAIXA,O.N3_SEQ,O.N3_CCONTAB,N.R_E_C_N_O_ RENON1,O.R_E_C_N_O_ RENON3 " + Chr ( 13 ) + Chr ( 10 )
	cQuery += "FROM "+RetSqlName("SN1") + " N " + Chr ( 13 ) + Chr ( 10 )
	cQuery += "INNER JOIN "+RetSqlName("SN3") + " O ON O.N3_FILIAL = N.N1_FILIAL " + Chr ( 13 ) + Chr ( 10 )
	cQuery += "AND O.N3_CBASE = N.N1_CBASE " + Chr ( 13 ) + Chr ( 10 )
	cQuery += "AND O.N3_ITEM = N.N1_ITEM " + Chr ( 13 ) + Chr ( 10 )
	cQuery += "AND O.D_E_L_E_T_ = ' ' " + Chr ( 13 ) + Chr ( 10 )
	cQuery += "INNER JOIN "+RetSqlName("SD1") + " D ON D.D1_FILIAL = N.N1_FILIAL " + Chr ( 13 ) + Chr ( 10 )
	cQuery += "AND D.D1_DOC = N.N1_NFISCAL " + Chr ( 13 ) + Chr ( 10 )
	cQuery += "AND D.D1_SERIE = N.N1_NSERIE " + Chr ( 13 ) + Chr ( 10 )
	cQuery += "AND D.D_E_L_E_T_ = ' ' " + Chr ( 13 ) + Chr ( 10 )
	cQuery += "WHERE N.N1_FILIAL = '" + xFilial("SN1") + "' " + Chr ( 13 ) + Chr ( 10 ) //Restringe a busca a filial do ambiente aberto (RpcSetEnv), evita erro no ATFA012 (AF012AutRot faz DbSeek usando xFilial('SN1') da filial corrente)
	cQuery += "AND N.N1_STATUS = '0' " + Chr ( 13 ) + Chr ( 10 )
	cQuery += "AND N.D_E_L_E_T_ = ' ' " + Chr ( 13 ) + Chr ( 10 )
	cQuery += "AND O.N3_TIPO <> '03' " + Chr ( 13 ) + Chr ( 10 )
	//Chamado 001005: filtro opcional por nota (sem parametro = todos os pendentes da filial, como antes)
	If !Empty(cDocFil)
		cQuery += "AND N.N1_NFISCAL = '" + PadR(cDocFil, TamSX3("N1_NFISCAL")[1]) + "' " + Chr ( 13 ) + Chr ( 10 )
		cQuery += "AND N.N1_NSERIE = '" + PadR(cSerFil, TamSX3("N1_NSERIE")[1]) + "' " + Chr ( 13 ) + Chr ( 10 )
	EndIf
	cQuery += "ORDER BY N.N1_CBASE,N.N1_ITEM,O.N3_ITEM "

	cQuery	:= ChangeQuery(cQuery)

	//Tratativa de erros
	Begin Sequence

		cAlias := MPSysOpenQuery(cQuery)

		//Parametros enviados no MSExecAuto
		aAdd( aParam, {"MV_PAR01", 2} ) //Mostra Lancamento CTB    = Nao
		aAdd( aParam, {"MV_PAR02", 1} ) //Repete Chapa             = Sim
		aAdd( aParam, {"MV_PAR03", 2} ) //Copiar Valores           = Nao
		aAdd( aParam, {"MV_PAR04", 2} ) //Exibe painel de detalhes = Nao
		aAdd( aParam, {"MV_PAR05", 2} ) //Contabilizar Online      = Sim
		aAdd( aParam, {"MV_PAR06", 2} ) //Aglutina lancamentos     = Nao

		//Setando os indices nas tabelas utilizadas
		SN1->(DbSetOrder(1))//N1_FILIAL+N1_CBASE+N1_ITEM
		SN3->(DbSetOrder(1))//N3_FILIAL+N3_CBASE+N3_ITEM+N3_TIPO+N3_BAIXA+N3_SEQ
		SNG->(DBSetOrder(1))//NG_FILIAL+NG_GRUPO
		SB1->(DBSetOrder(1))//B1_FILIAL+B1_COD
		SF4->(DBSetOrder(1))//F4_FILIAL+F4_CODIGO
		SN4->(DBSetOrder(1))//N4_FILIAL+N4_CBASE+N4_ITEM+N4_TIPO+...
		SD1->(DbSetOrder(1))//D1_FILIAL+D1_DOC+D1_SERIE+D1_FORNEC+D1_LOJA+D1_PRODUTO+D1_ITEM

		(cAlias)->( DbGoTop() )
		While (cAlias)->( !EoF() )
			//Posiciona no registro do ativo (SN1)
			SN1->( DbgoTo( (cAlias)->RENON1 ) )
			If SN1->(EoF())
				cErroRot += "["+AllTrim((cAlias)->N1_CBASE)+"-"+AllTrim((cAlias)->N1_ITEM)+"] Registro SN1 nao localizado (RECNO invalido) " + Chr ( 13 ) + Chr ( 10 )
			ElseIf SN1->N1_FILIAL != (cAlias)->N1_FILIAL
				cErroRot += "["+AllTrim(SN1->N1_CBASE)+"-"+AllTrim(SN1->N1_ITEM)+"] Falha na filial divergente na SN1: " + (cAlias)->N1_FILIAL + Chr ( 13 ) + Chr ( 10 )
			Else

				If SF4->(MsSeek(PadR(SubStr((cAlias)->N1_FILIAL,1,6),10)+(cAlias)->D1_TES))
					If SF4->F4_BENSATF != '1' .And. SF4->F4_ATUATF != 'S'
						cErroRot += "["+AllTrim(SN1->N1_CBASE)+"-"+AllTrim(SN1->N1_ITEM)+"] Tipo de TES de entrada nao e valido para classificacao automatica: " + SF4->F4_CODIGO + Chr ( 13 ) + Chr ( 10 )
						(cAlias)->(DbSkip())
						Loop
					EndIf

				EndIf
				//Verifica o grupo do bem (SB1) com base no codigo do produto (SN1)
				cFilSN1 := (cAlias)->N1_FILIAL
				aCab    := {}
				nPos := AScan(aCache, {|x| x[1] == SN1->N1_PRODUTO})
				If nPos > 0
					cGrupo  := aCache[nPos][2]
					cGrpPrd := aCache[nPos][3]
				Else
					cGrupo  := POSICIONE('SB1',1,PadR(SubStr((cAlias)->N1_FILIAL,1,6),10)+SN1->N1_PRODUTO,"B1_XGPBEM")
					cGrpPrd := POSICIONE('SB1',1,PadR(SubStr((cAlias)->N1_FILIAL,1,6),10)+SN1->N1_PRODUTO,"B1_GRUPO")
					AAdd(aCache, {SN1->N1_PRODUTO, cGrupo, cGrpPrd})
				EndIf

				//Chamado 001005 - MIT031 Transposicao de Ativo Fixo: veiculo (B1_GRUPO = VEIA) vai para o Grupo de Bens 2300 - Veiculos
				If AllTrim(cGrpPrd) == F02_PRDVEIA
					cGrupo := PadR(F02_BEMVEIA, nTamGrp)
				EndIf

				//Grupo do bem nao encontrado: ignora o ativo
				If Empty(cGrupo)
					cErroRot += "["+AllTrim(SN1->N1_CBASE)+"-"+AllTrim(SN1->N1_ITEM)+"] Grupo do bem nao encontrado para o produto: " + SN1->N1_PRODUTO + Chr ( 13 ) + Chr ( 10 )
					(cAlias)->(DbSkip())
					Loop
				EndIf

				//Monta o cabecalho do ativo
				AAdd(aCab,{"N1_CBASE"  , SN1->N1_CBASE  ,NIL})
				AAdd(aCab,{"N1_ITEM"   , SN1->N1_ITEM   ,NIL})
				AAdd(aCab,{"N1_AQUISIC", SN1->N1_AQUISIC,NIL})
				AAdd(aCab,{"N1_DESCRIC", SN1->N1_DESCRIC,NIL})
				AAdd(aCab,{"N1_QUANTD" , SN1->N1_QUANTD ,NIL})
				AAdd(aCab,{"N1_CHAPA"  , SN1->N1_CBASE  ,NIL})
				AAdd(aCab,{"N1_PATRIM" , SN1->N1_PATRIM ,NIL})
				AAdd(aCab,{"N1_GRUPO"  , cGrupo         ,NIL})
				AAdd(aCab,{"N1_STATUS" , '1'            ,NIL})
				If Empty(SN1->N1_DTCLASS) //Chamado 001048 - fora do ATFA240 o ATFA012 nao grava a data de classificacao
					AAdd(aCab,{"N1_DTCLASS", dDataBase  ,NIL})
				EndIf

				aCab := FWVetByDic(aCab, "SN1", .F.)

				aItens := {}
				//Posiciona no movimento do ativo (SN3) e monta itens com base no grupo do bem (SNG)
				SN3->(DbgoTo((cAlias)->RENON3))
				If SN3->(EoF())
					cErroRot += "["+AllTrim((cAlias)->N1_CBASE)+"-"+AllTrim((cAlias)->N1_ITEM)+"] Registro SN3 nao localizado (RECNO invalido) " + Chr ( 13 ) + Chr ( 10 )
				ElseIf SN3->N3_FILIAL != (cAlias)->N1_FILIAL
					cErroRot += "["+AllTrim((cAlias)->N1_CBASE)+"-"+AllTrim((cAlias)->N1_ITEM)+"] Falha na filial divergente na SN3: " + (cAlias)->N1_FILIAL + Chr ( 13 ) + Chr ( 10 )
				ElseIf SN3->N3_TIPO == '03'
					(cAlias)->(DbSkip())
					Loop
				Else
					If SNG->(MsSeek(XFilial("SNG")+cGrupo))

						cN3CCONTAB  := SNG->NG_CCONTAB
						cN3cDep     := SNG->NG_CDEPREC
						cN3dDep     := SNG->NG_CCDEPR
						nTxBep      := SNG->NG_TXDEPR1
						//ID29 - CAMPOS PREENCHIDOS AUTOMATICAMENTE
						AAdd(aItens,{;
							{"N3_CBASE"   , SN3->N3_CBASE                    ,NIL},;
							{"N3_ITEM"    , SN3->N3_ITEM                     ,NIL},;
							{"N3_TIPO"    , SN3->N3_TIPO                     ,NIL},;
							{"N3_BAIXA"   , SN3->N3_BAIXA                    ,NIL},;
							{"N3_HISTOR"  , UPPER(Alltrim(SN1->N1_DESCRIC))  ,NIL},;
							{"N3_CCDESP"  , SN3->N3_CUSTBEM                  ,NIL},;   //N3_CCDESSP (Cc Des Despr - Centro de Custo de Despesa de Depreciação)
						    {"N3_CCCDEP"  , SN3->N3_CUSTBEM                  ,NIL},;   //N3_CCCDEP (Cc Depr Ac - Centro de Custo de Depreciação Acumulada)
						    {"N3_CCCDES"  , SN3->N3_CUSTBEM                  ,NIL},;   //N3_CCCDES (Cc Cor Dep - Centro de Custo de Correção da Depreciação)
						    {"N3_CCCORR"  , SN3->N3_CUSTBEM                  ,NIL},;   //N3_CCCORR (Cc Correcao - Centro de Custo de Correção Monetária)
						    {"N3_SUBCTA"  , SN3->N3_SUBCCON                  ,NIL},;   //N3_SUBCTA (Item Despesa - Código do Item da Conta da Despesa da depreciação)
						    {"N3_SUBCDEP" , SN3->N3_SUBCCON                  ,NIL},;   //N3_SUBCDEP (Item Ds.Dep. - Código do Item da Conta de Despesa de Depreciação)
						    {"N3_SUBCCDE" , SN3->N3_SUBCCON                  ,NIL},;   //N3_SUBCDE (Item Dep.Ac. - Código do Item da Conta de Depreciação Acumulada)
						    {"N3_SUBCDES" , SN3->N3_SUBCCON                  ,NIL},;   //N3_SUBCDES (Item C.Dep. - Código do Item da Conta de Correção da Depreciação)
						    {"N3_SUBCCOR" , SN3->N3_SUBCCON                  ,NIL},;   //N3_SUBCOR (Item Cor.Bem - Código do Item da Conta de Correção Monetária)
						    {"N3_CLVL"    , SN3->N3_CLVLCON                  ,NIL},;   //N3_CLVL (ClVl Despesa - Classe de Valor da Despesa da Depreciação)
						    {"N3_CLVLDEP" , SN3->N3_CLVLCON                  ,NIL},;   //N3_CLVLDEP (ClVl Des.Dep. - Classe de Valor de Despesa de Depreciação)
						    {"N3_CLVLCDE" , SN3->N3_CLVLCON                  ,NIL},;   //N3_CLVLCDE (ClVl Dep.Acu. - Classe de Valor de Depreciação Acumulada)
						    {"N3_CLVLDES" , SN3->N3_CLVLCON                  ,NIL},;   //N3_CLVLDES (ClVl Cor.Dep. - Classe de Valor de Correção da Depreciação)
						    {"N3_CLVLCOR" , SN3->N3_CLVLCON                  ,NIL},;   //N3_CLVLCOR (ClVl Correc. - Classe de Valor de Correção Monetária)
						    {"N3_CCONTAB" , cN3CCONTAB                       ,NIL},;
							{"N3_CDEPREC" , cN3cDep                          ,NIL},;
							{"N3_CCDEPR"  , cN3dDep                          ,NIL},;
							{"N3_TXDEPR1" , nTxBep                           ,NIL},;
							{"N3_DINDEPR" , dIndDepr                         ,NIL}})

						aItens := FWVetByDic(aItens, "SN3", .T.)

					Else
						cErroRot += "["+AllTrim((cAlias)->N1_CBASE)+"-"+AllTrim((cAlias)->N1_ITEM)+"] Grupo SNG nao encontrado: " + cGrupo + Chr ( 13 ) + Chr ( 10 )
					EndIf
				EndIf

				//Verifica se o registro esta duplicado
				cChave := (cAlias)->N1_CBASE + (cAlias)->N1_ITEM

				If "|" + cChave + "|" $ cProcess
					(cAlias)->(DbSkip())
					Loop
				EndIf

				cProcess += cChave + "|"

				If Len(aItens) > 0 .And. Len(aCab) > 0
					If AScan(aItens[1], {|x| x[1] == "N3_CCONTAB"}) > 0
						nPos := AScan(aItens[1], {|x| x[1] == "N3_CCONTAB"})
						If nPos > 0
							If Empty(aItens[1][nPos][2])
								cErroRot += "["+AllTrim(SN1->N1_CBASE)+"-"+AllTrim(SN1->N1_ITEM)+"] Conta contabil (N3_CCONTAB) nao encontrada no grupo " + cGrupo + Chr(13)+Chr(10)
								(cAlias)->(DbSkip())
								Loop
							EndIf
						EndIf
					EndIf

					//Classifica o ativo via MSExecAuto
					MSExecAuto({|a,b,c,d| ATFA012(a,b,c,d)},aCab,aItens,4,aParam)

					If lMsErroAuto
						If !lOpenEnv
							cErroRot += "ERRO EXECAUTO - "
							cErroRot += "[" + AllTrim(SN1->N1_CBASE) + "-" + AllTrim(SN1->N1_ITEM) + "] Erro ao classificar ativo. " + Chr ( 13 ) + Chr ( 10 )
						Else
							aErro := GetAutoGRLog()
							For nX := 1 To Len(aErro)
								cErroRot += "[" + AllTrim(SN1->N1_CBASE) + "-" + AllTrim(SN1->N1_ITEM) + "] " + aErro[nX] + Chr ( 13 ) + Chr ( 10 )
							Next nX
						EndIf
						lFlag := .F.
					Else

						//Numeracao unica por Grupo do Bem (sem filtro de filial).
						//Lock por grupo: serializa a alocacao entre o Schedule de
						//uma filial e o botao manual (AF240) de outra, evitando que
						//duas execucoes concorrentes gerem o mesmo codigo.
						cBase   := ""
						lLocked := .F.
						cLockNm := "F02ATF12_" + AllTrim(cGrupo)

						For nTenta := 1 To 30
							If LockByName(cLockNm, .F., .F., .F.)
								lLocked := .T.
								Exit
							EndIf
							Sleep(1000)
						Next nTenta

						If !lLocked
							cErroRot += "["+AllTrim(SN1->N1_CBASE)+"-"+AllTrim(SN1->N1_ITEM)+"] Timeout ao obter lock de numeracao do grupo " + AllTrim(cGrupo) + Chr ( 13 ) + Chr ( 10 )
						Else
							cBase := fNxtBase(cGrupo, nTamGrp, nTamCbase)
						EndIf

						SN1->( DbgoTo( (cAlias)->RENON1 ) )

						If Empty(cBase)
							If lLocked
								cErroRot += "["+AllTrim(SN1->N1_CBASE)+"-"+AllTrim(SN1->N1_ITEM)+"] Falha ao obter a classificacao do ativo. " + Chr ( 13 ) + Chr ( 10 )
								UnLockByName(cLockNm, .F., .F., .F.)
								lLocked := .F.
							EndIf
						Else

							// Chamado 001072 - a classificação não grava mais Bem em Construção (N1_SLBMCON = D1_ITEMCTA) nem
							// Item do Bem em Construção (N1_CDCONTR = "0001") no Tipo Ativo "03" (ID245 / chamado 000956):
							// esses campos ficam para o processo padrão de Agrupamento de Bem em Construção.

							//Ajustar o CBASE classificado, o grupo e o status nos registros do ativo (SN1) e movimento (SN3)
							RecLock("SN1",.F.)
							SN1->N1_CBASE   := cBase
							SN1->N1_ITEM    := '0001'
							SN1->N1_GRUPO   := cGrupo
							SN1->N1_STATUS  := '1' //Classificado
							If Empty(SN1->N1_DTCLASS) //Chamado 001048
								SN1->N1_DTCLASS := dDataBase
							EndIf
							SN1->(MsUnLock())

							RecLock("SN3",.F.)
							SN3->N3_CBASE   := cBase
							SN3->N3_ITEM    := '0001'
							SN3->N3_CDEPREC := cN3cDep
							SN3->N3_CCDEPR  := cN3dDep
							SN3->(MsUnLock())

							//Ajustar o CBASE classificado nos itens de controle do ativo (SN4)
							If !Empty(cBase)
								aRecnoSN4 := {}
								SN4->(dbSeek(xFilial("SN4") + PadR(AllTrim((cAlias)->N1_CBASE), TamSX3("N4_CBASE")[1]) + ;
									PadR(AllTrim((cAlias)->N1_ITEM), TamSX3("N4_ITEM")[1])))

								While SN4->(!EOF()) .And. SN4->N4_FILIAL == xFilial("SN4") .And. ;
										AllTrim(SN4->N4_CBASE) == AllTrim((cAlias)->N1_CBASE) .And. ;
										AllTrim(SN4->N4_ITEM) == AllTrim((cAlias)->N1_ITEM)
									AAdd(aRecnoSN4, SN4->(Recno()))
									SN4->(dbSkip())
								EndDo
								For nX := 1 To Len(aRecnoSN4)
									SN4->(dbGoTo(aRecnoSN4[nX]))
									RecLock("SN4", .F.)
									SN4->N4_CBASE   := cBase
									SN4->N4_ITEM    := '0001'
									SN4->(MsUnLock())
								Next nX

							EndIf

							lFlag := .T.

						EndIf

						//Libera o lock somente apos gravar o codigo definitivo
						If lLocked
							UnLockByName(cLockNm, .F., .F., .F.)
							lLocked := .F.
						EndIf
					EndIf
				EndIf
			EndIf

			(cAlias)->(DbSkip())
		EndDo

		(cAlias)->(DbCloseArea())

	End Sequence

	//Rede de seguranca: se ocorrer break/erro entre o lock e a liberacao normal,
	//garante que o lock nao fique preso (critico no modo interativo/botao AF240,
	//onde a sessao do usuario permaneceria travando a numeracao do grupo).
	If lLocked
		UnLockByName(cLockNm, .F., .F., .F.)
		lLocked := .F.
	EndIf

	ErrorBlock(bErrBlq)

	//Exibe resultado: interativo = MsgInfo/MsgAlert, JOB = Conout
	If !lOpenEnv
		If Empty(cErroRot) .And. lFlag
			MsgInfo("Classificacao realizada com sucesso!")
		Else
			If Empty(cErroRot) .And. !lFlag
				MsgAlert("Nenhum ativo encontrado para classificacao!")
			Else
				MsgAlert(cErroRot)
			EndIf
		EndIf
	Else
		Conout("------------------------------------")
		Conout("F02ATF12 - Classificacao automatica de ativos")
		If Empty(cErroRot) .And. lFlag
			Conout("Concluido sem erros.")
		Else
			If Empty(cErroRot) .And. !lFlag
				Conout("Nenhum ativo encontrado para classificacao!")
			Else
				Conout("ERROS:" + Chr ( 13 ) + Chr ( 10 ) + cErroRot)
			EndIf
		EndIf
		Conout("------------------------------------")
	EndIf

	SetFunName(cFunAnt)
	AEval(aArea, {|area| FWRestArea(area)})

Return
/*/{Protheus.doc} fTabSN1
    Retorna as tabelas fisicas da SN1 no escopo da unicidade do codigo do bem.
    A SN1 e exclusiva: cada empresa possui tabela propria e o RetSqlName resolve
    apenas pela empresa aberta. O parametro CMV_ATF001 lista as empresas do
    escopo (separadas por "/"), permitindo estender a unicidade a outras empresas
    (ex.: grupo 02) sem alteracao de codigo. Vazio = apenas a empresa corrente.
@type       static function
@author     Wanderley
@since      27/07/2026
@return     array, Nomes de tabela validos no banco
/*/
Static Function fTabSN1()
	Local aRet  := {}
	Local aEmp  := {}
	Local cEmps := AllTrim(SuperGetMV("CMV_ATF001", .F., "01"))
	Local cTab  := ""
	Local nI    := 0

	If !Empty(cEmps)
		aEmp := StrTokArr(cEmps, "/")
	Else
		aEmp := { cEmpAnt }
	EndIf

	For nI := 1 To Len(aEmp)
		cTab := "SN1" + AllTrim(aEmp[nI]) + "0"
		//Valida existencia para nao derrubar a query com ORA-00942
		If TCCanOpen(cTab) .And. AScan(aRet, {|x| x == cTab}) == 0
			AAdd(aRet, cTab)
		EndIf
	Next nI

	//Garante a empresa corrente na lista
	cTab := RetSqlName("SN1")
	If AScan(aRet, {|x| x == cTab}) == 0
		AAdd(aRet, cTab)
	EndIf

Return aRet

/*/{Protheus.doc} fNxtBase
    Retorna o proximo codigo do bem (N1_CBASE) para o Grupo do Bem informado.
    Unicidade sem filtro de filial: considera todas as filiais e, via CMV_ATF001,
    todas as empresas do escopo (UNION). Registros deletados sao considerados,
    para nao reaproveitar numeracao.
@type       static function
@author     Wanderley
@since      27/07/2026
@param      cGrupo   , character, Grupo do Bem (B1_XGPBEM / N1_GRUPO)
@param      nTamGrp  , numeric  , Tamanho do campo N1_GRUPO
@param      nTamCbase, numeric  , Tamanho do campo N1_CBASE
@return     character, Codigo do bem, ou vazio em caso de falha
/*/
Static Function fNxtBase(cGrupo, nTamGrp, nTamCbase)
	Local aTab  := fTabSN1()
	Local cQry  := ""
	Local cAls  := GetNextAlias()
	Local cRet  := ""
	Local cGrp  := AllTrim(cGrupo)
	Local nIni  := nTamGrp + 1
	Local nSeq  := 0
	Local nI    := 0

	If Len(aTab) == 0
		Return ""
	EndIf

	cQry += "SELECT MAX(MAXSEQ) MAXSEQ FROM ( " + Chr(13) + Chr(10)

	For nI := 1 To Len(aTab)
		If nI > 1
			cQry += " UNION ALL " + Chr(13) + Chr(10)
		EndIf
		cQry += "SELECT MAX(SUBSTR(N1_CBASE," + cValToChar(nIni) + ",6)) MAXSEQ "                   + Chr(13) + Chr(10)
		cQry += "  FROM " + aTab[nI] + " "                                                          + Chr(13) + Chr(10)
		cQry += " WHERE N1_CBASE LIKE '" + cGrp + "%' "                                             + Chr(13) + Chr(10)
		cQry += "   AND LENGTH(RTRIM(N1_CBASE)) = " + cValToChar(nIni + 5) + " "                    + Chr(13) + Chr(10)
		cQry += "   AND SUBSTR(N1_CBASE," + cValToChar(nIni) + ",6) BETWEEN '000000' AND '999999' " + Chr(13) + Chr(10)
	Next nI

	cQry += ") "

	cQry := ChangeQuery(cQry)
	MPSysOpenQuery(cQry, cAls)

	If !(cAls)->(EoF())
		nSeq := Val((cAls)->MAXSEQ)
	EndIf

	(cAls)->(DbCloseArea())

	nSeq++

	If nSeq <= 999999
		cRet := PadR(cGrp + StrZero(nSeq, 6), nTamCbase)
	EndIf

Return cRet

/*/{Protheus.doc} CtlErrEx
    Controle de erro por break sequence
@type       function
@author     Ronaldo Dantas
@since      21/04/2026
@version    1.0
@param      oErroArq, object, Objeto com o erro
@return     Nil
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
