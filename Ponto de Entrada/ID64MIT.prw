#INCLUDE "PROTHEUS.CH"
#include "tbiconn.ch"
#INCLUDE 'FWMVCDef.ch'
#Include "Totvs.ch"
#include "rwmake.ch"

//Variveis Estaticas
Static cTitulo := "Monitor de Compensação (Automatica)"
Static cAliasMVC := "Z13"

/*/{Protheus.doc} ID64MIT
Monitor de Compensação Automática - Função principal que inicializa o browse MVC
@type function
@author Fabio Favaretto
@since 23/04/2025
@version 1.0
@return Nil, Não retorna valor
@example U_ID64MIT()
@see ID64CTR, ID64MIT0, ID64MIT1
/*/
User Function ID64SMART()
    //Cria o MsApp
    MsApp():New('SIGACOM')
    oApp:CreateEnv()

    //Seta o tema do Protheus (SUNSET = Vermelho; OCEAN = Azul)
    PtSetTheme("OCEAN")

    //Define o programa que será executado após o login
    oApp:cStartProg    := 'U_ID64MIT'

    //Seta Atributos
    __lInternet := .T.

    //Inicia a Janela
    oApp:Activate()
Return Nil

User Function ID64MIT()
	Local aArea   := FWGetArea()
	Local oBrowse
	Local aSeek			:= {}

	// Rotina descontinuada - substituída pelo Monitor de Compensação Automática U_F0121201 (MIT044 ID212) - Saulo Colpa - 14/09/2026
	Help(" ", 1, "ID64MITDESC", , "Esta rotina foi descontinuada.", 1, 0, , , , , , ;
		{"Utilize o Monitor de Compensação Automática (U_F0121201) disponível no menu do Financeiro."})
	FWRestArea(aArea)
	Return Nil

	Private aRotina 	:= {}
	Private _cFilante	:= cFilant
	Private _cES_XID64	:= SuperGetMv("ES_XID64",.F.,"PA|PC|AT|VS")


	//Definicao do menu
	aRotina := MenuDef()

	//Instanciando o browse
	oBrowse := FWMBrowse():New()
	oBrowse:SetAlias(cAliasMVC)
	oBrowse:SetDescription(cTitulo)
	oBrowse:DisableDetails()

	aAdd(aSeek,{"Filial" 			,{{" "	,"C" , TAMSX3('Z13_FILIAL')[1] 	, 0 ,"Z13_FILIAL","@!"}}, 1, .T. } )
	aAdd(aSeek,{"ID" 				,{{" "	,"C" , TAMSX3('Z13_ID')[1] 		, 0 ,"Z13_ID","@!"}}, 1, .T. } )
	aAdd(aSeek,{"Status" 			,{{" "	,"C" , TAMSX3('Z13_STATUS')[1] 	, 0 ,"Z13_STATUS","@!"}}, 1, .T. } )

	oBrowse:SetSeek(.T.,aSeek)


	//Adicionando as Legendas
	oBrowse:AddLegend( "Z13->Z13_STATUS == '1'", "GREEN",    "OK" )
	oBrowse:AddLegend( "Z13->Z13_STATUS == '2'", "RED",      "ERRO" )
	oBrowse:AddLegend( "Z13->Z13_STATUS == '3'", "YELLOW",   "AGUARDANDO" )

	//Ativa a Browse
	oBrowse:Activate()

	FWRestArea(aArea)
Return Nil

/*/{Protheus.doc} MenuDef
Define as opções de menu disponíveis no browse
@type functionID64CTR
@author Fabio Favaretto
@since 23/04/2025
@version 1.0
@return aRotina, Array, Opções de menu para o browse
@description Função padrão MVC que retorna as opções de menu disponíveis na tela de browse
/*/
Static Function MenuDef()
	Local aRotina := {}
	Local aSubMnu1 := {}
	Local aSubMnu2 := {}

	//Adicionando opcoes do menu
	ADD OPTION aRotina TITLE "Reprocessar Automação"    	  ACTION "U_ID64CTR()"    	    OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Reprocessar Erros"    	  ACTION "U_ID64MIT7()"    	    OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Visualizar"               	  ACTION "VIEWDEF.ID64MIT"      OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE 'Compensar Manual'                ACTION aSubMnu1         		OPERATION 9 ACCESS 0
	ADD OPTION aRotina TITLE 'Buscar Titulos'                ACTION aSubMnu2         		OPERATION 9 ACCESS 0
	ADD OPTION aRotina TITLE "Incluir"                 	 ACTION "VIEWDEF.ID64MIT"    OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE "Alterar"                  ACTION "VIEWDEF.ID64MIT"    OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Excluir"    				ACTION "VIEWDEF.ID64MIT"    OPERATION 5 ACCESS 0

	// adiciona opções no submenu
	ADD OPTION aSubMnu1 TITLE 'Compensar Todos'        ACTION 'U_ID64MIT4'  OPERATION 3 ACCESS 0

	// adiciona opções no submenu
	ADD OPTION aSubMnu2 TITLE 'Buscar Titulos RA'   	   ACTION 'U_ID64MIT3'   OPERATION 3 ACCESS 0
	ADD OPTION aSubMnu2 TITLE 'Buscar Titulos NCC'   	   ACTION 'U_ID64MIT6'   OPERATION 3 ACCESS 0

Return aRotina

/*/{Protheus.doc} ModelDef
Define a estrutura de dados do modelo MVC
@type function
@author Fabio Favaretto
@since 23/04/2025
@version 1.0
@return oModel, Object, Objeto de modelo de dados
@description Função padrão MVC que define a estrutura de dados do modelo
             para a tabela Z13 (Monitor de Compensação)
@see ViewDef
/*/
Static Function ModelDef()
	Local oStruct := FWFormStruct(1, cAliasMVC)
	Local oModel
	Local bPre := Nil
	Local bPos := Nil
	Local bCancel := Nil


	//Cria o modelo de dados para cadastro
	oModel := MPFormModel():New("CAOA01M", bPre, bPos, /*bCommit*/, bCancel)
	oModel:AddFields("Z13MASTER", /*cOwner*/, oStruct)
	oModel:SetDescription(cTitulo)
	oModel:GetModel("Z13MASTER"):SetDescription( "Dados de - " + cTitulo)
	oModel:SetPrimaryKey({'Z13_FILIAL,Z13_ID,Z13_STATUS'})
Return oModel

/*/{Protheus.doc} ViewDef
Define a visualização do modelo MVC
@type function
@author Fabio Favaretto
@since 23/04/2025
@version 1.0
@return oView, Object, Objeto de visualização
@description Função padrão MVC que define como os dados do modelo serão exibidos na interface
@see ModelDef
/*/
Static Function ViewDef()
	Local oModel := FWLoadModel("ID64MIT")
	Local oStruct := FWFormStruct(2, cAliasMVC)
	Local oView

	//Cria a visualizacao do cadastro
	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField("VIEW_ZZ4", oStruct, "Z13MASTER")
	oView:CreateHorizontalBox("TELA" , 100 )
	oView:SetOwnerView("VIEW_ZZ4", "TELA")

Return oView

/*/{Protheus.doc} ID64CTR
Função de controle para processamento de compensações financeiras
@type function
@author Fabio Favaretto
@since 23/04/2025
@version 1.0
@return Nil, Não retorna valor
@example U_ID64CTR()
@see ID64MIT3, ID64MIT4
@description Chama as rotinas de compensação de títulos entre contas a pagar e receber
/*/
User Function ID64CTR()

		U_ID64MIT3() // Busca Titulos RA
		U_ID64MIT6() // Busca Titulos NCC
		U_ID64MIT4() // Compensa Titulos

Return

/*/{Protheus.doc} ID64MIT3
Função para buscar títulos RA (Recibo de Adiantamento) que podem ser compensados
@type function
@author Fabio Favaretto
@since 23/04/2024
@version 1.0
@description Realiza uma consulta SQL para encontrar títulos RA e NF com valores iguais
para o mesmo cliente (CNPJ) que podem ser compensados entre si. A consulta verifica:
- Títulos não deletados
- Tipos NF e RA
- Com saldo maior que zero
- Mesmo valor entre os títulos
- Mesmo CNPJ do cliente
A gravação na tabela Z13 mantém os tipos originais vindos da query, garantindo flexibilidade
@see ID64MIT4, ID64MIT6
/*/
User Function ID64MIT3()
	Local cTabFin := "TMPSE1"
	Local aResults := {}
	Local aValidatedResults := {}
	Local nIndex
	Local nRegistrosInseridos := 0
	Local aProcessados := {}
	Local nIndex2
	Local cValores := StrTran(AllTrim(_cES_XID64), "|", "','")
	Local cXtap    := "% AND RTRIM(E1_XTPSAP) NOT IN ('" + cValores + "') %" // CHAMADO 000420
	Local cTpDest  := ID64TPD()                                      // tipos de destino (NF|FT|DP) - SM 03/11/2026
	Local cTipos   := "%'" + StrTran(cTpDest, "|", "','") + "','RA'%"
	Local cRazoes  := "%'" + StrTran(U_ID64RZL(), "|", "','") + "'%"      // razões especiais admitidas - SM 14/11/2026
    Local nPosCred := 0
    Local nPosDeb := 0

	// Executa a consulta SQL
	BeginSql Alias cTabFin
		SELECT
			e1.E1_FILIAL       AS filial,
			e1.E1_PREFIXO      AS prefixo,
			e1.E1_NUM          AS codigo,
			e1.E1_PARCELA      AS parcela,
			e1.E1_TIPO         AS tipo,
			e1.E1_CLIENTE      AS cliente,
			e1.E1_LOJA         AS loja,
			c.A1_CGC           AS cnpj,
			e1.E1_NOMCLI       AS nome,
			e1.E1_EMISSAO      AS emissao,
			e1.E1_VENCTO       AS vencimento,
			e1.E1_VENCREA      AS vencimento_real,
			e1.E1_VALOR        AS valor,
			e1.E1_SALDO        AS saldo,
			e1.R_E_C_N_O_	   AS rece1,
			e1.E1_XTPSAP	   AS xtpsap,
			e1.E1_XNUMATR	   AS xnumatr,
			e1.E1_XCODRAZ	   AS xcodraz
		FROM
			%table:SE1% e1
		JOIN
			%table:SA1% c
			ON c.A1_COD = e1.E1_CLIENTE
			AND c.A1_LOJA = e1.E1_LOJA
			AND c.D_E_L_E_T_ = ''
		WHERE
			e1.D_E_L_E_T_ = ''
			AND e1.E1_TIPO IN (%Exp:cTipos%) // Tipos de destino parametrizados (FS_C012121) e mesmo cliente/loja - MIT044 ID212 - SM 03/11/2026 (cenário 181) - Saulo Colpa
			AND e1.E1_SALDO > 0
			AND e1.E1_XNUMATR <> ''
			AND (RTRIM(e1.E1_NUMBOR) IS NULL OR RTRIM(e1.E1_NUMBOR) = '') // Título em borderô não é compensado - MIT044 ID212 - Saulo Colpa - 01/10/2026
			AND (RTRIM(e1.E1_XCODRAZ) IS NULL OR RTRIM(e1.E1_XCODRAZ) = '' OR RTRIM(e1.E1_XCODRAZ) IN (%Exp:cRazoes%)) // Razões Especiais admitidas (FS_C012122/123/124); a matriz do par é validada em ID64RAZ - SM 14/11/2026 - Saulo Colpa - 25/11/2026
			AND EXISTS (
				SELECT 1
				FROM %table:SE1% e2
				JOIN %table:SA1% c2
				  ON c2.A1_COD = e2.E1_CLIENTE
				 AND c2.A1_LOJA = e2.E1_LOJA
				 AND c2.D_E_L_E_T_ = ''
				WHERE
					e2.D_E_L_E_T_ = ''
                    AND e2.E1_FILIAL = e1.E1_FILIAL  // Chamado 000420 - Regra: Mesma Empresa
					AND e2.E1_TIPO IN (%Exp:cTipos%) // Tipos de destino parametrizados (FS_C012121) e mesmo cliente/loja - MIT044 ID212 - SM 03/11/2026 (cenário 181) - Saulo Colpa
					AND e2.E1_SALDO > 0
					AND c2.A1_CGC = c.A1_CGC
					AND e2.E1_CLIENTE = e1.E1_CLIENTE // mesmo cliente e loja (MIT v05 item 3.1.5) - SM 03/11/2026
					AND e2.E1_LOJA = e1.E1_LOJA
					AND e2.E1_VALOR = e1.E1_VALOR
					AND e2.E1_XNUMATR = e1.E1_XNUMATR
					AND (RTRIM(e2.E1_NUMBOR) IS NULL OR RTRIM(e2.E1_NUMBOR) = '') // Título em borderô não é compensado - MIT044 ID212 - Saulo Colpa - 01/10/2026
					AND (RTRIM(e2.E1_XCODRAZ) IS NULL OR RTRIM(e2.E1_XCODRAZ) = '' OR RTRIM(e2.E1_XCODRAZ) IN (%Exp:cRazoes%)) // Razões Especiais admitidas (FS_C012122/123/124); a matriz do par é validada em ID64RAZ - SM 14/11/2026 - Saulo Colpa - 25/11/2026
					AND e2.R_E_C_N_O_ <> e1.R_E_C_N_O_
			)
			%Exp:cXtap%
		ORDER BY
			c.A1_CGC,
			e1.E1_VALOR,
			e1.E1_EMISSAO
	EndSql

	// Processa os resultados da consulta
	While (cTabFin)->(!EOF())
		AAdd(aResults, { (cTabFin)->filial, (cTabFin)->prefixo, (cTabFin)->codigo, (cTabFin)->parcela, (cTabFin)->tipo, (cTabFin)->cliente, ;
		(cTabFin)->loja, (cTabFin)->cnpj, (cTabFin)->nome, (cTabFin)->emissao, (cTabFin)->vencimento, (cTabFin)->vencimento_real, ;
                         (cTabFin)->valor, (cTabFin)->saldo, (cTabFin)->rece1, (cTabFin)->xtpsap, ;
                         (cTabFin)->xnumatr, (cTabFin)->xcodraz })
		(cTabFin)->(DbSkip())
	Enddo

		// Valida os resultados do array e monta um novo array com as informações validadas
	aProcessados := {}

	If Len(aResults) > 0
		For nIndex := 1 To Len(aResults)
				// Verifica se este item já foi processado
			If AScan(aProcessados, nIndex) == 0
					// Procura um par válido para este item
				For nIndex2 := nIndex + 1 To Len(aResults)
						// Verifica se este segundo item já foi processado
					If AScan(aProcessados, nIndex2) == 0
							// Verifica se formam um par válido (mesmo CNPJ, mesmo valor, tipos complementares)
						If AllTrim(aResults[nIndex][8]) == AllTrim(aResults[nIndex2][8]) .And.;
						   aResults[nIndex][6] == aResults[nIndex2][6] .And. aResults[nIndex][7] == aResults[nIndex2][7] .And.; // mesmo cliente e loja - SM 03/11/2026
						   aResults[nIndex][17] == aResults[nIndex2][17] .And.; // mesma atribuição - SM 14/11/2026
						   aResults[nIndex][13] == aResults[nIndex2][13] .And.;
						   ( (ID64DST(aResults[nIndex][5], cTpDest) .And. AllTrim(aResults[nIndex2][5]) == "RA") .Or.;
							 (AllTrim(aResults[nIndex][5]) == "RA" .And. ID64DST(aResults[nIndex2][5], cTpDest)) ) .And.; // tipos de destino parametrizados - SM 03/11/2026
							 Empty(U_ID64RAZ(aResults[nIndex][18], aResults[nIndex][16], aResults[nIndex2][18], aResults[nIndex2][16])) // matriz de Razão Especial - SM 14/11/2026
								// Adiciona os pares validados ao novo array
                            AAdd(aValidatedResults, aResults[nIndex])
							AAdd(aValidatedResults, aResults[nIndex2])
								// Marca ambos como processados
							AAdd(aProcessados, nIndex)
							AAdd(aProcessados, nIndex2)
								Exit // Sai do loop interno após encontrar o par
						EndIf
					EndIf
				Next
			EndIf
		Next
	EndIf

	(cTabFin)->(DbCloseArea())

	// Insere os resultados na tabela Z13
	If Len(aValidatedResults) > 0
		For nIndex := 1 To Len(aValidatedResults) Step 2
			// Verifica se o par de títulos já existe antes de inserir
			If !VerificaTituloExistente(aValidatedResults[nIndex][2], aValidatedResults[nIndex][3], aValidatedResults[nIndex][5], ;
			                            aValidatedResults[nIndex + 1][2], aValidatedResults[nIndex + 1][3], aValidatedResults[nIndex + 1][5])

                // Determina qual é o RA e qual é o NF para padronizar a gravação
				If AllTrim(aValidatedResults[nIndex][5]) == "RA"
                    // Primeiro item é RA, segundo é NF
                    nPosCred := nIndex
                    nPosDeb := nIndex + 1
                Else
                    // Primeiro item é NF, segundo é RA
                    nPosCred := nIndex + 1
                    nPosDeb := nIndex
                EndIf

                If aValidatedResults[nPosCred][13] == aValidatedResults[nPosDeb][13]
                    RecLock("Z13", .T.)
                    Z13->Z13_FILIAL := aValidatedResults[nPosCred][1]
                    Z13->Z13_ID     := GetSXENum("Z13", "Z13_ID")
                    Z13->Z13_DTHR   := substr(DToC(Date(), "dd/mm/yy") + " às " + Time(),1,19)
                    Z13->Z13_TPFIN  := "1"
                    Z13->Z13_LOG    := "Inclusão automatica RA - aguardando processamento"
                    Z13->Z13_STATUS := "3"
                    // Z13_1 = RA (Crédito)
                    Z13->Z13_1PREFI := aValidatedResults[nPosCred][2]
                    Z13->Z13_1NUM   := aValidatedResults[nPosCred][3]
                    Z13->Z13_1PARCE := aValidatedResults[nPosCred][4]
                    Z13->Z13_1TIPO  := AllTrim(aValidatedResults[nPosCred][5])
                    Z13->Z13_1CLIEN := aValidatedResults[nPosCred][6]
                    Z13->Z13_1LOJA  := aValidatedResults[nPosCred][7]
                    Z13->Z13_1DESCC := aValidatedResults[nPosCred][9]
                    Z13->Z13_1EMIS  := Stod(aValidatedResults[nPosCred][10])
                    Z13->Z13_1VENC  := Stod(aValidatedResults[nPosCred][11])
                    Z13->Z13_1VENCR := Stod(aValidatedResults[nPosCred][12])
                    Z13->Z13_1VALOR := aValidatedResults[nPosCred][13]
                    Z13->Z13_1SALDO := aValidatedResults[nPosCred][14]
                    Z13->Z13_REC1   := aValidatedResults[nPosCred][15]
                    // Z13_2 = NF (Débito)
                    Z13->Z13_2PREFI := aValidatedResults[nPosDeb][2]
                    Z13->Z13_2NUM   := aValidatedResults[nPosDeb][3]
                    Z13->Z13_2PARCE := aValidatedResults[nPosDeb][4]
                    Z13->Z13_2TIPO  := AllTrim(aValidatedResults[nPosDeb][5])
                    Z13->Z13_2FORNE := aValidatedResults[nPosDeb][6]
                    Z13->Z13_2LOJA  := aValidatedResults[nPosDeb][7]
                    Z13->Z13_2DESCF := aValidatedResults[nPosDeb][9]
                    Z13->Z13_2EMISS := Stod(aValidatedResults[nPosDeb][10])
                    Z13->Z13_2VENC  := Stod(aValidatedResults[nPosDeb][11])
                    Z13->Z13_2VENCR := Stod(aValidatedResults[nPosDeb][12])
                    Z13->Z13_2VALOR := aValidatedResults[nPosDeb][13]
                    Z13->Z13_2SALDO := aValidatedResults[nPosDeb][14]
                    Z13->Z13_REC2  := aValidatedResults[nPosDeb][15]

                    Z13->(MsUnlock())
                    nRegistrosInseridos++
                EndIf
			EndIf
		Next
	EndIf

Return

/*/{Protheus.doc} ID64MIT4
Processamento dos títulos identificados para compensação
@type function
@author Fabio Favaretto
@since 23/04/2025
@version 1.0
@return Nil, Não retorna valor
@example U_ID64MIT4()
@see ID64MIT3, ID64MIT5
@description Busca registros com status "Aguardando" (3) na tabela Z13 e executa
             a compensação entre títulos RA/NCC e NF chamando a função ID64MIT5
@history 09/12/2026, Joni, Chamado 001053 (GAP 212 v2) - ignora as linhas da compensação por chave (Z13_MODAL = C)
/*/
User Function ID64MIT4()
	Local cTabFin  := "TMPSZ13"
	Local cIdProcess, cCliente, cLoja, cPrefixo1, cNum1, cParcela1, cTipo1, cPrefixo2, cNum2, cParcela2, cTipo2, nSaldoComp, cFil
	Local nRecNoZ13
	Local cFiltMod := ID64CHM() // linhas da compensação por chave ficam fora do motor por par - GAP 212 v2 - Chamado 001053

	BeginSql Alias cTabFin
	SELECT
		Z13_FILIAL,
		Z13_ID,
		Z13_1CLIEN,
		Z13_1LOJA,
		Z13_1PREFI,
		Z13_1NUM,
		Z13_1PARCE,
		Z13_1TIPO,
		Z13_2PREFI,
		Z13_2NUM,
		Z13_2PARCE,
		Z13_2TIPO,
		Z13_1SALDO,
		R_E_C_N_O_ AS NRECNOZ13,
		Z13_REC1,
		Z13_REC2
	FROM %table:Z13% Z13
	WHERE Z13_TPFIN = '1'
	  AND Z13_STATUS = '3'
	  AND D_E_L_E_T_ <> '*'
	  %Exp:cFiltMod%
	ORDER BY
		Z13_FILIAL,
		R_E_C_N_O_
	EndSql

	// Processa os resultados da consulta
	While (cTabFin)->(!EOF())

		// Atribui os valores dos campos às variáveis
		cFil	   := (cTabFin)->Z13_FILIAL
		cIdProcess := (cTabFin)->Z13_ID
		cCliente   := (cTabFin)->Z13_1CLIENnRec1NoSE1
		cLoja      := (cTabFin)->Z13_1LOJA
		cPrefixo1  := (cTabFin)->Z13_1PREFI
		cNum1      := (cTabFin)->Z13_1NUM
		cParcela1  := (cTabFin)->Z13_1PARCE
		cTipo1     := (cTabFin)->Z13_1TIPO
		cPrefixo2  := (cTabFin)->Z13_2PREFI
		cNum2      := (cTabFin)->Z13_2NUM
		cParcela2  := (cTabFin)->Z13_2PARCE
		cTipo2     := (cTabFin)->Z13_2TIPO
		nSaldoComp := (cTabFin)->Z13_1SALDO
		nRecNoZ13  := (cTabFin)->NRECNOZ13
		nRec1NoSE1 := (cTabFin)->Z13_REC1
		nRec2NoSE1 := (cTabFin)->Z13_REC2

		U_ID64MIT5(cIdProcess, cCliente, cLoja, cPrefixo1, cNum1, cParcela1, cTipo1, cPrefixo2, cNum2, cParcela2, cTipo2, nSaldoComp, nRecNoZ13,cFil,nRec1NoSE1,nRec2NoSE1)

		(cTabFin)->(DbSkip())
	Enddo

	(cTabFin)->(DbCloseArea())
Return

/*/{Protheus.doc} ID64MIT5
Executa a compensação entre títulos RA/NCC e NF usando MaIntBxCR
@type function
@author Fabio Favaretto
@since 23/04/2025
@version 1.0
@param cIdProcess, Character, ID do processo na tabela Z13
@param cCliente, Character, Código do cliente
@param cLoja, Character, Loja do cliente
@param cPrefixo1, Character, Prefixo do primeiro título (RA ou NCC)
@param cNum1, Character, Número do primeiro título (RA ou NCC)
@param cParcela1, Character, Parcela do primeiro título (RA ou NCC)
@param cTipo1, Character, Tipo do primeiro título (RA ou NCC)
@param cPrefixo2, Character, Prefixo do segundo título (NF)
@param cNum2, Character, Número do segundo título (NF)
@param cParcela2, Character, Parcela do segundo título (NF)
@param cTipo2, Character, Tipo do segundo título (NF)
@param nSaldoComp, Numeric, Valor do saldo a ser compensado
@param nRecNoZ13, Numeric, RecNo do registro atual
@return Nil, Não retorna valor
@example U_ID64MIT5(cIdProcess, cCliente, cLoja, cPrefixo1, cNum1, cParcela1, cTipo1, cPrefixo2, cNum2, cParcela2, cTipo2, nSaldoComp, nRecNoZ13)
@see ID64MIT4
@description Efetua a compensação entre títulos RA/NCC (adiantamento/crédito) e NF (nota fiscal)
             utilizando a função MaIntBxCR e atualiza o status na tabela Z13
@history 02/12/2026, Joni, Chamado 001028 - pelo schedule (sem tela) os movimentos da compensação gravam a origem
         F0121201 (E5_ORIGEM e FK1_ORIGEM), a mesma da compensação feita pelo monitor, no lugar de "RPC"
@history 09/12/2026, Joni, Chamado 001053 (GAP 212 v2) - com FS_CHVCOMP ligado, par com título de chave cuja
         integridade não foi confirmada fica com erro até a regularização (lista _aChvBlq do U_ID64CHV)
/*/
User Function ID64MIT5(cIdProcess, cCliente, cLoja, cPrefixo1, cNum1, cParcela1, cTipo1, cPrefixo2, cNum2, cParcela2, cTipo2, nSaldoComp, nRecNoZ13, cFil, nRec1NoSE1, nRec2NoSE1)
	Local lRetOK := .T.
	Local aArea  := GetArea()
	Local nTaxaCM := 0.00
	Local aTxMoeda := {}
	Local dDtComp := CTOD("  /  /    ")
	Local lTitulo1Encontrado := .F.
	Local lTitulo2Encontrado := .F.
	Local cTipoCredito := ""
	Local cPrefixoCredito := ""
	Local cNumCredito := ""
	Local cParcelaCredito := ""
	Local cPrefixoNF := ""
	Local cNumNF := ""
	Local cParcelaNF := ""
	Local cTipoNF := ""
	// Conferência do resultado da compensação - MIT044 ID212 - Saulo Colpa - 29/09/2026
	Local nRecno1   := 0
	Local nValCr    := 0
	Local nValNf    := 0
	Local cBordCr   := ""
	Local cBordNf   := ""
	Local cRazCr    := ""
	Local cRazNf    := ""
	Local cTpSapCr  := ""
	Local cTpSapNf  := ""
	Local cMotRaz   := ""
	Local cCliCr    := ""
	Local cCliNf    := ""
	Local nSldCrAnt := 0
	Local nSldNfAnt := 0
	Local nSldCrDep := 0
	Local nSldNfDep := 0
	Local dEmisNF   := CTOD("  /  /    ")
	Local dDtBase   := dDataBase
	Local cMotivo   := ""
	Local cDiag     := ""
	Local cRegraDt  := ""
	Local dDataFin  := SuperGetMv("MV_DATAFIN", .F., CToD(""))
	Local dUlMes    := SuperGetMv("MV_ULMES", .F., CToD(""))
	Local lCompOK   := .F.
	Local aE5Antes  := {} // Chamado 001028 - 02/12/2026

	Private nRecnoNDF
	Private nRecnoE1
	// Captura do log automático do MaIntBxCR (rotina ExecAuto) - MIT044 ID212 - Saulo Colpa - 29/09/2026
	Private lMsErroAuto    := .F.
	Private lMsHelpAuto    := .T.
	Private lAutoErrNoFile := .T.

	// Determina qual é o título de crédito (RA/NCC) e qual é NF
	/*
		- CAMPOS DO "Z13" PRECISAM ESTAR EXATAMENTE IGUAIS AS DO "SE2"
	*/
	If AllTrim(cTipo1) $ "RA|NCC"

		cPrefixoCredito := 	PadR(cPrefixo1,TAMSX3('E2_PREFIXO')[1])		//ALTERADO POR: EDUARDO.FILHO EM 30/06/2025
		cNumCredito 	:= 	PadR(cNum1,TAMSX3('E2_NUM')[1])				//ALTERADO POR: EDUARDO.FILHO EM 30/06/2025
		cParcelaCredito := 	PadR(cParcela1,TAMSX3('E2_PARCELA')[1])		//ALTERADO POR: EDUARDO.FILHO EM 30/06/2025
		cTipoCredito 	:= 	PadR(cTipo1,TAMSX3('E2_TIPO')[1])			//ALTERADO POR: EDUARDO.FILHO EM 30/06/2025
		/* ----------------------------------------------------------------------------------------------------------- */
		cPrefixoNF 		:= 	Padr(cPrefixo2,TAMSX3('E2_PREFIXO')[1])		//ALTERADO POR: EDUARDO.FILHO EM 30/06/2025
		cNumNF 			:= 	Padr(cNum2,TAMSX3('E2_NUM')[1])				//ALTERADO POR: EDUARDO.FILHO EM 30/06/2025
		cParcelaNF 		:= 	Padr(cParcela2,TAMSX3('E2_PARCELA')[1])		//ALTERADO POR: EDUARDO.FILHO EM 30/06/2025
		cTipoNF			:=  Padr(cTipo2,TAMSX3('E2_TIPO')[1])			//ALTERADO POR: EDUARDO.FILHO EM 30/06/2025
	Else
		cPrefixoCredito := 	Padr(cPrefixo2,TAMSX3('E2_PREFIXO')[1])		//ALTERADO POR: EDUARDO.FILHO EM 30/06/2025
		cNumCredito 	:= 	Padr(cNum2,TAMSX3('E2_NUM')[1])				//ALTERADO POR: EDUARDO.FILHO EM 30/06/2025
		cParcelaCredito := 	Padr(cParcela2,TAMSX3('E2_PARCELA')[1])		//ALTERADO POR: EDUARDO.FILHO EM 30/06/2025
		cTipoCredito 	:= 	Padr(cTipo2,TAMSX3('E2_TIPO')[1])			//ALTERADO POR: EDUARDO.FILHO EM 30/06/2025
		/* ----------------------------------------------------------------------------------------------------------- */
		cPrefixoNF 		:= 	Padr(cPrefixo1,TAMSX3('E2_PREFIXO')[1])		//ALTERADO POR: EDUARDO.FILHO EM 30/06/2025
		cNumNF 			:= 	Padr(cNum1,TAMSX3('E2_NUM')[1])				//ALTERADO POR: EDUARDO.FILHO EM 30/06/2025
		cParcelaNF 		:= 	Padr(cParcela1,TAMSX3('E2_PARCELA')[1])		//ALTERADO POR: EDUARDO.FILHO EM 30/06/2025
		cTipoNF			:=  Padr(cTipo1,TAMSX3('E2_TIPO')[1])			//ALTERADO POR: EDUARDO.FILHO EM 30/06/2025
	EndIf

	dbSelectArea("SE1")
	SE1->(dbSetOrder(1))

	// Validação real dos títulos pelo RecNo: existem, não excluídos, com saldo - MIT044 ID212 - Saulo Colpa - 29/09/2026
	SE1->(DbGoto(nRec1NoSE1))
	nRecno1 := SE1->(Recno())
	lTitulo1Encontrado := SE1->(!Eof()) .And. !SE1->(Deleted()) .And. SE1->E1_SALDO > 0 .And. AllTrim(SE1->E1_TIPO) == AllTrim(cTipoCredito)
	If lTitulo1Encontrado
		dDtComp   := SE1->E1_EMISSAO
		nValCr    := SE1->E1_VALOR
		nSldCrAnt := SE1->E1_SALDO
		cBordCr   := AllTrim(SE1->E1_NUMBOR)
		cRazCr    := AllTrim(SE1->E1_XCODRAZ)
		cTpSapCr  := AllTrim(SE1->E1_XTPSAP)
		cCliCr    := SE1->E1_CLIENTE + SE1->E1_LOJA
	EndIf

	SE1->(DbGoto(nRec2NoSE1))
	nRecnoE1 := SE1->(Recno())
	lTitulo2Encontrado := SE1->(!Eof()) .And. !SE1->(Deleted()) .And. SE1->E1_SALDO > 0 .And. AllTrim(SE1->E1_TIPO) == AllTrim(cTipoNF)
	If lTitulo2Encontrado
		dEmisNF   := SE1->E1_EMISSAO
		nValNf    := SE1->E1_VALOR
		nSldNfAnt := SE1->E1_SALDO
		cBordNf   := AllTrim(SE1->E1_NUMBOR)
		cRazNf    := AllTrim(SE1->E1_XCODRAZ)
		cTpSapNf  := AllTrim(SE1->E1_XTPSAP)
		cCliNf    := SE1->E1_CLIENTE + SE1->E1_LOJA
	EndIf

	// Compensação parcial não é permitida na rotina automática: valor e saldo dos dois títulos
	// precisam ser iguais no momento da execução - MIT044 ID212 - Saulo Colpa - 30/09/2026
	If lTitulo1Encontrado .And. lTitulo2Encontrado
		// Matriz de Razão Especial x Tipo Doc CAOA, revalidada antes de compensar - SM 14/11/2026 - Saulo Colpa - 25/11/2026
		cMotRaz := U_ID64RAZ(cRazCr, cTpSapCr, cRazNf, cTpSapNf, AllTrim(cTipoCredito), AllTrim(cTipoNF))
		// Título de chave com integridade não confirmada não é processado até a regularização - GAP 212 v2 - Chamado 001053
		// (a lista só existe com FS_CHVCOMP ligado; desligado, nada muda)
		If Type("_aChvBlq") == "A" .And. Len(_aChvBlq) > 0 .And. (aScan(_aChvBlq, nRecno1) > 0 .Or. aScan(_aChvBlq, nRecnoE1) > 0)
			cMotRaz := "Título da compensação por chave com integridade não confirmada - aguardando regularização"
		EndIf
		If !Empty(cMotRaz)
			cMotivo := cMotRaz
		// Título em borderô não é compensado - MIT044 ID212 - Saulo Colpa - 01/10/2026
		ElseIf !Empty(cBordNf)
			cMotivo := "Título " + AllTrim(cTipoNF) + " no borderô " + cBordNf + " - não compensável enquanto estiver em borderô"
		ElseIf !Empty(cBordCr)
			cMotivo := "Título " + AllTrim(cTipoCredito) + " no borderô " + cBordCr + " - não compensável enquanto estiver em borderô"
		ElseIf cCliCr <> cCliNf // mesmo cliente e loja (MIT v05 item 3.1.5) - SM 03/11/2026
			cMotivo := "Cliente/loja diferentes: " + AllTrim(cTipoCredito) + " " + AllTrim(cCliCr) + " x " + AllTrim(cTipoNF) + " " + AllTrim(cCliNf)
		ElseIf nValCr <> nValNf
			cMotivo := "Divergência de valor: " + AllTrim(cTipoCredito) + " " + Transform(nValCr, "@E 999,999,999,999.99") + ;
			           " x " + AllTrim(cTipoNF) + " " + Transform(nValNf, "@E 999,999,999,999.99") + " - compensação parcial não permitida"
		ElseIf nSldCrAnt <> nSldNfAnt
			cMotivo := "Saldos diferentes: " + AllTrim(cTipoCredito) + " " + Transform(nSldCrAnt, "@E 999,999,999,999.99") + ;
			           " x " + AllTrim(cTipoNF) + " " + Transform(nSldNfAnt, "@E 999,999,999,999.99") + " - compensação parcial não permitida"
		EndIf
	EndIf

	If !Empty(cMotivo)
		DbSelectArea('Z13')
		Z13->(DbGoto(nRecNoZ13))
		RecLock('Z13', .F.)
		Z13->Z13_status := "2"
		Z13->Z13_LOG    := "Erro na compensação: " + cMotivo + " - " + DToc(Date()) + " " + Time()
		Z13->(MsUnlock())
		lRetOK := .F.

	// Se ambos os títulos foram encontrados, executa a compensação
	ElseIf lTitulo1Encontrado .And. lTitulo2Encontrado
		// Rotina automática: nunca contabiliza on-line nem exibe lançamento - MIT044 ID212 - Saulo Colpa - 29/09/2026
		// (o PERGUNTE("FIN330") deixou de ser lido; a contabilização ocorre depois, pela rotina off-line)
		lContabiliza := .F. // Contabiliza On Line ?
		lDigita := .F. // Mostra Lanc Contab ?
		lAglutina := .F.

		SE1->(dbSetOrder(1))

		// NF X RA/NCC
		aRecRA  := { nRecno1 }
		aRecSE1 := { nRecnoE1 }

		// Data da compensação: data do servidor (Date()), alinhado com o Financeiro - Chamado 001082 - 18/12/2026
		// Antes (MIT044 ID212, 29/09/2026) era a maior emissão entre crédito e NF, e a baixa saía na SE5 com a data
		// da emissão, não com a do processamento. A MaIntBxCR grava a baixa na dDataBase, por isso ela recebe Date().
		dDtComp  := Date()
		cRegraDt := "data do servidor"
		dDataBase := dDtComp

		SE1->(DbGoto(nRecnoE1))
		cFilant:=SE1->E1_FILORIG
		If Empty(cFilant) // Título sem filial de origem: usa a filial do próprio título - MIT044 ID212 - Saulo Colpa - 29/09/2026
			cFilant := SE1->E1_FILIAL
		EndIf

		cDiag := "Data comp. " + DToC(dDataBase) + " (" + cRegraDt + ") | Emissão NF " + DToC(dEmisNF) + " | Filial " + AllTrim(cFilant) + ;
		         " | Contab.on-line N (sempre off-line)" + ;
		         " | MV_DATAFIN " + DToC(dDataFin) + " | MV_ULMES " + DToC(dUlMes)

		// Pelo schedule: movimentos de compensação que os títulos já têm, para gravar a origem só nos novos - Chamado 001028 - 02/12/2026
		If IsBlind()
			aE5Antes := ID64E5({nRecno1, nRecnoE1})
		EndIf

		// Compensação dentro de transação, com conferência do saldo lida direto do banco - MIT044 ID212 - Saulo Colpa - 29/09/2026
		lMsErroAuto := .F.
		Begin Transaction
			If MaIntBxCR(3, aRecSE1, , aRecRA, , {lContabiliza, lAglutina, lDigita, .F., .F., .F.}, , , , , nSaldoComp, , , , nTaxaCM, aTxMoeda)
				nSldCrDep := ID64SLD(nRecno1)
				nSldNfDep := ID64SLD(nRecnoE1)
				If lMsErroAuto
					cMotivo := "MaIntBxCR registrou erro no log automático: " + ID64LOG()
					DisarmTransaction()
				ElseIf nSldCrDep < nSldCrAnt .And. nSldNfDep < nSldNfAnt
					lCompOK := .T.
					// Pelo schedule o padrão grava a origem "RPC" (FunName do job): grava F0121201 - Chamado 001028 - 02/12/2026
					If IsBlind()
						ID64ORI({nRecno1, nRecnoE1}, aE5Antes)
					EndIf
				Else
					cMotivo := "MaIntBxCR retornou sucesso sem baixar o saldo dos títulos"
					DisarmTransaction()
				EndIf
			Else
				cMotivo := "Falha na execução do MaIntBxCR" + Iif(lMsErroAuto, ": " + ID64LOG(), "")
				DisarmTransaction()
			EndIf
		End Transaction

		cFilant   := _cFilante
		dDataBase := dDtBase

		// Confirmação após o encerramento da transação, lendo o banco (não o buffer da SE1):
		// se algo interno desarmou a transação, o commit desfez a baixa e não pode constar como sucesso
		nSldCrDep := ID64SLD(nRecno1)
		nSldNfDep := ID64SLD(nRecnoE1)
		If lCompOK
			lCompOK := nSldCrDep < nSldCrAnt .And. nSldNfDep < nSldNfAnt
			If !lCompOK
				cMotivo := "Baixa desfeita ao encerrar a transação (transação desarmada internamente pelo MaIntBxCR)" + Iif(lMsErroAuto, ": " + ID64LOG(), "")
			EndIf
		EndIf

		cDiag += " | Saldo crédito " + cValToChar(nSldCrAnt) + "->" + cValToChar(nSldCrDep) + ;
		         " | Saldo NF " + cValToChar(nSldNfAnt) + "->" + cValToChar(nSldNfDep)

		DbSelectArea('Z13')
		Z13->(DbGoto(nRecNoZ13))
		RecLock('Z13', .F.)
		If lCompOK
			Z13->Z13_status := "1"
			Z13->Z13_LOG := "REGISTRADO PROCESSADO COM SUCESSO - O TITULO JÁ FOI COMPENSADO - " + DToc(Date()) + " " + Time() + " | " + cDiag
			Z13->(MsUnlock())
			confirmsx8()
		Else
			Z13->Z13_status := "2"
			Z13->Z13_LOG := "Erro na compensação: " + cMotivo + " - " + DToc(Date()) + " - " + Time() + " | " + cDiag
			Z13->(MsUnlock())
			rollbacksx8()
		EndIf

		lRetOK := lCompOK

	Else
		DbSelectArea('Z13')
		Z13->(DbGoto(nRecNoZ13))
		RecLock('Z13', .F.)
		Z13->Z13_status := "2"

		If !lTitulo1Encontrado
			Z13->Z13_LOG := "Erro na compensação: Título " + AllTrim(cTipoCredito) + " não localizado, excluído ou sem saldo (RecNo " + cValToChar(nRec1NoSE1) + ") - " + DToc(Date()) + " " + Time()
		ElseIf !lTitulo2Encontrado
			Z13->Z13_LOG := "Erro na compensação: Título " + AllTrim(cTipoNF) + " não localizado, excluído ou sem saldo (RecNo " + cValToChar(nRec2NoSE1) + ") - " + DToc(Date()) + " " + Time()
		EndIf

		Z13->(MsUnlock())
		lRetOK := .F.
	EndIf

	RestArea(aArea)
Return lRetOK




/*/{Protheus.doc} ID64MIT6
Função para buscar títulos NCC (Nota de Crédito de Cliente - Devolução) para compensação
@type function
@author Fabio Favaretto
@since 23/04/2024
@version 1.0
@description Realiza uma consulta SQL para encontrar títulos NCC e NF com valores iguais
para o mesmo cliente (CNPJ) que podem ser compensados entre si. A consulta verifica:
- Títulos não deletados
- Tipos NF e NCC
- Com saldo maior que zero
- Mesmo valor entre os títulos
- Mesmo CNPJ do cliente
A gravação na tabela Z13 mantém os tipos originais vindos da query, garantindo flexibilidade
@see ID64MIT3, ID64MIT4
/*/

User Function ID64MIT6()
	Local cTabFin             := "TMPSE1"
	Local aResults            := {}
	Local aValidatedResults   := {}
	Local nIndex              := 0
    Local nIndex2             := 0
	Local nRegistrosInseridos := 0
    Local cValores := StrTran(AllTrim(_cES_XID64), "|", "','")
	Local cXtap    := "% AND RTRIM(E1_XTPSAP) NOT IN ('" + cValores + "') %" // CHAMADO 000420
	Local cTpDest  := ID64TPD()                                      // tipos de destino (NF|FT|DP) - SM 03/11/2026
	Local cTipos   := "%'" + StrTran(cTpDest, "|", "','") + "','NCC'%"
	Local cRazoes  := "%'" + StrTran(U_ID64RZL(), "|", "','") + "'%"      // razões especiais admitidas - SM 14/11/2026
    Local nPosCred := 0
    Local nPosDeb  := 0
    Local aProcessados := {}

	// Executa a consulta SQL
	BeginSql Alias cTabFin
		SELECT
			e1.E1_FILIAL       AS filial,
			e1.E1_PREFIXO      AS prefixo,
			e1.E1_NUM          AS codigo,
			e1.E1_PARCELA      AS parcela,
			e1.E1_TIPO         AS tipo,
			e1.E1_CLIENTE      AS cliente,
			e1.E1_LOJA         AS loja,
			c.A1_CGC           AS cnpj,
			e1.E1_NOMCLI       AS nome,
			e1.E1_EMISSAO      AS emissao,
			e1.E1_VENCTO       AS vencimento,
			e1.E1_VENCREA      AS vencimento_real,
			e1.E1_VALOR        AS valor,
			e1.E1_SALDO        AS saldo,
			e1.R_E_C_N_O_	   AS rece1,
			e1.E1_XTPSAP	   AS xtpsap,
			e1.E1_XNUMATR	   AS xnumatr,
			e1.E1_XCODRAZ	   AS xcodraz
		FROM
			%table:SE1% e1
		JOIN
			%table:SA1% c
			ON c.A1_COD = e1.E1_CLIENTE
			AND c.A1_LOJA = e1.E1_LOJA
			AND c.D_E_L_E_T_ = ''
		WHERE
			e1.D_E_L_E_T_ = ''
			AND e1.E1_TIPO IN (%Exp:cTipos%) // Tipos de destino parametrizados (FS_C012121) e mesmo cliente/loja - MIT044 ID212 - SM 03/11/2026 (cenário 181) - Saulo Colpa
			AND e1.E1_SALDO > 0
			AND e1.E1_XNUMATR <> ''
			AND (RTRIM(e1.E1_NUMBOR) IS NULL OR RTRIM(e1.E1_NUMBOR) = '') // Título em borderô não é compensado - MIT044 ID212 - Saulo Colpa - 01/10/2026
			AND (RTRIM(e1.E1_XCODRAZ) IS NULL OR RTRIM(e1.E1_XCODRAZ) = '' OR RTRIM(e1.E1_XCODRAZ) IN (%Exp:cRazoes%)) // Razões Especiais admitidas (FS_C012122/123/124); a matriz do par é validada em ID64RAZ - SM 14/11/2026 - Saulo Colpa - 25/11/2026
			AND EXISTS (
				SELECT 1
				FROM %table:SE1% e2
				JOIN %table:SA1% c2
				  ON c2.A1_COD = e2.E1_CLIENTE
				 AND c2.A1_LOJA = e2.E1_LOJA
				 AND c2.D_E_L_E_T_ = ''
				WHERE
					e2.D_E_L_E_T_ = ' '
                    AND e2.E1_FILIAL = e1.E1_FILIAL  // Chamado 000420 - Regra: Mesma Empresa
					AND e2.E1_TIPO IN (%Exp:cTipos%) // Tipos de destino parametrizados (FS_C012121) e mesmo cliente/loja - MIT044 ID212 - SM 03/11/2026 (cenário 181) - Saulo Colpa
					AND e2.E1_SALDO > 0
					AND c2.A1_CGC = c.A1_CGC
					AND e2.E1_CLIENTE = e1.E1_CLIENTE // mesmo cliente e loja (MIT v05 item 3.1.5) - SM 03/11/2026
					AND e2.E1_LOJA = e1.E1_LOJA
					AND e2.E1_VALOR = e1.E1_VALOR
					AND e2.E1_XNUMATR = e1.E1_XNUMATR
					AND (RTRIM(e2.E1_NUMBOR) IS NULL OR RTRIM(e2.E1_NUMBOR) = '') // Título em borderô não é compensado - MIT044 ID212 - Saulo Colpa - 01/10/2026
					AND (RTRIM(e2.E1_XCODRAZ) IS NULL OR RTRIM(e2.E1_XCODRAZ) = '' OR RTRIM(e2.E1_XCODRAZ) IN (%Exp:cRazoes%)) // Razões Especiais admitidas (FS_C012122/123/124); a matriz do par é validada em ID64RAZ - SM 14/11/2026 - Saulo Colpa - 25/11/2026
					AND e2.R_E_C_N_O_ <> e1.R_E_C_N_O_
			)
			%Exp:cXtap%
		ORDER BY
			c.A1_CGC,
			e1.E1_VALOR,
			e1.E1_XNUMATR,
			e1.E1_EMISSAO
	EndSql

	// Processa os resultados da consulta
	While (cTabFin)->(!EOF())
		AAdd(aResults, { (cTabFin)->filial, (cTabFin)->prefixo, (cTabFin)->codigo, (cTabFin)->parcela, ;
                         (cTabFin)->tipo, (cTabFin)->cliente, (cTabFin)->loja, (cTabFin)->cnpj, ;
                         (cTabFin)->nome, (cTabFin)->emissao, (cTabFin)->vencimento, (cTabFin)->vencimento_real, ;
                         (cTabFin)->valor, (cTabFin)->saldo, (cTabFin)->rece1, (cTabFin)->xtpsap, ;
                         (cTabFin)->xnumatr, (cTabFin)->xcodraz })
		(cTabFin)->(DbSkip())
	Enddo

    // Valida os resultados e monta pares NF x NCC
    aProcessados := {}

    If Len(aResults) > 0
        For nIndex := 1 To Len(aResults)
			// Verifica se este item já foi processado
            If AScan(aProcessados, nIndex) == 0
				// Procura um par válido para este item
                For nIndex2 := nIndex + 1 To Len(aResults)
					// Verifica se este segundo item já foi processado
                    If AScan(aProcessados, nIndex2) == 0
						// Verifica se formam um par válido (mesmo CNPJ, mesmo valor, tipos complementares)
                        If AllTrim(aResults[nIndex][8]) == AllTrim(aResults[nIndex2][8]) .And.;
                           aResults[nIndex][6] == aResults[nIndex2][6] .And. aResults[nIndex][7] == aResults[nIndex2][7] .And.; // mesmo cliente e loja - SM 03/11/2026
                           aResults[nIndex][17] == aResults[nIndex2][17] .And.; // mesma atribuição - SM 14/11/2026
                           aResults[nIndex][13] == aResults[nIndex2][13] .And.;
                           ( (AllTrim(aResults[nIndex][5]) == "NCC" .And. ID64DST(aResults[nIndex2][5], cTpDest)) .Or.;
                             (ID64DST(aResults[nIndex][5], cTpDest) .And. AllTrim(aResults[nIndex2][5]) == "NCC") ) .And.; // tipos de destino parametrizados - SM 03/11/2026
                             Empty(U_ID64RAZ(aResults[nIndex][18], aResults[nIndex][16], aResults[nIndex2][18], aResults[nIndex2][16])) // matriz de Razão Especial - SM 14/11/2026
							// Adiciona os pares validados ao novo array
                            AAdd(aValidatedResults, aResults[nIndex])
                            AAdd(aValidatedResults, aResults[nIndex2])
							// Marca ambos como processados
                            AAdd(aProcessados, nIndex)
                            AAdd(aProcessados, nIndex2)
							Exit // Sai do loop interno após encontrar o par
                        EndIf
                    EndIf
                Next
            EndIf
        Next
    EndIf

	(cTabFin)->(DbCloseArea())

	// Insere os resultados na tabela Z13
	If Len(aValidatedResults) > 0
		For nIndex := 1 To Len(aValidatedResults) Step 2
			// Verifica se o par de títulos já existe antes de inserir
			If !VerificaTituloExistente(aValidatedResults[nIndex][2], aValidatedResults[nIndex][3], aValidatedResults[nIndex][5], ;
			                            aValidatedResults[nIndex + 1][2], aValidatedResults[nIndex + 1][3], aValidatedResults[nIndex + 1][5])

				// Determina qual é o NCC e qual é o NF para padronizar a gravação
				If AllTrim(aValidatedResults[nIndex][5]) == "NCC"
                    // Primeiro item é NCC, segundo é NF
                    nPosCred := nIndex
                    nPosDeb  := nIndex + 1
                Else
                    // Primeiro item é NF, segundo é NCC
                    nPosCred := nIndex + 1
                    nPosDeb  := nIndex
                EndIf

                If aValidatedResults[nPosCred][13] == aValidatedResults[nPosDeb][13]
                    RecLock("Z13", .T.)
                    Z13->Z13_FILIAL := aValidatedResults[nPosCred][1]
                    Z13->Z13_ID     := GetSXENum("Z13", "Z13_ID")
                    Z13->Z13_DTHR   := substr(DToC(Date(), "dd/mm/yy") + " às " + Time(),1,19)
                    Z13->Z13_TPFIN  := "1"
                    Z13->Z13_LOG    := "Inclusão automatica NCC - aguardando compensação"
                    Z13->Z13_STATUS := "3"

                    // Z13_1 = NCC (Devolução)
                    Z13->Z13_1PREFI := aValidatedResults[nPosCred][2]
                    Z13->Z13_1NUM   := aValidatedResults[nPosCred][3]
                    Z13->Z13_1PARCE := aValidatedResults[nPosCred][4]
                    Z13->Z13_1TIPO  := AllTrim(aValidatedResults[nPosCred][5])
                    Z13->Z13_1CLIEN := aValidatedResults[nPosCred][6]
                    Z13->Z13_1LOJA  := aValidatedResults[nPosCred][7]
                    Z13->Z13_1DESCC := aValidatedResults[nPosCred][9]
                    Z13->Z13_1EMIS  := Stod(aValidatedResults[nPosCred][10])
                    Z13->Z13_1VENC  := Stod(aValidatedResults[nPosCred][11])
                    Z13->Z13_1VENCR := Stod(aValidatedResults[nPosCred][12])
                    Z13->Z13_1VALOR := aValidatedResults[nPosCred][13]
                    Z13->Z13_1SALDO := aValidatedResults[nPosCred][14]
                    Z13->Z13_REC1   := aValidatedResults[nPosCred][15]

                    // Z13_2 = NF
                    Z13->Z13_2PREFI := aValidatedResults[nPosDeb][2]
                    Z13->Z13_2NUM   := aValidatedResults[nPosDeb][3]
                    Z13->Z13_2PARCE := aValidatedResults[nPosDeb][4]
                    Z13->Z13_2TIPO  := AllTrim(aValidatedResults[nPosDeb][5])
                    Z13->Z13_2FORNE := aValidatedResults[nPosDeb][6]
                    Z13->Z13_2LOJA  := aValidatedResults[nPosDeb][7]
                    Z13->Z13_2DESCF := aValidatedResults[nPosDeb][9]
                    Z13->Z13_2EMISS := Stod(aValidatedResults[nPosDeb][10])
                    Z13->Z13_2VENC  := Stod(aValidatedResults[nPosDeb][11])
                    Z13->Z13_2VENCR := Stod(aValidatedResults[nPosDeb][12])
                    Z13->Z13_2VALOR := aValidatedResults[nPosDeb][13]
                    Z13->Z13_2SALDO := aValidatedResults[nPosDeb][14]
                    Z13->Z13_REC2  := aValidatedResults[nPosDeb][15]

                    Z13->(MsUnlock())
                    nRegistrosInseridos++
                EndIf
			EndIf
		Next
	EndIf

Return

/*/{Protheus.doc} ID64RZP
Lê um dos parâmetros de Razão Especial da compensação automática, com o
conteúdo padrão quando o parâmetro não existe ou está vazio
@type function
@author Saulo Colpa
@since 25/11/2026
@version 1212510
@param nQual, Numeric, 1 = razões livres (FS_C012122), 2 = razão MEMO (FS_C012123), 3 = razões restritas (FS_C012124)
@return Character, lista no formato "A|B|C", em maiúsculas e sem espaços
/*/
Static Function ID64RZP(nQual)
	Local cNome := ""
	Local cPadr := ""
	Local cVal  := ""

	Do Case
		Case nQual == 1
			cNome := "FS_C012122"
			cPadr := "A"
		Case nQual == 2
			cNome := "FS_C012123"
			cPadr := "F"
		Otherwise
			cNome := "FS_C012124"
			cPadr := "J|M|N|O|S|V|X"
	EndCase

	cVal := Upper(StrTran(AllTrim(SuperGetMv(cNome, .F., cPadr)), " ", ""))
	If Empty(cVal)
		cVal := cPadr
	EndIf

Return cVal

/*/{Protheus.doc} ID64RZL
Lista completa das Razões Especiais admitidas na compensação automática
(livres + MEMO + restritas), para uso nas consultas
@type function
@author Saulo Colpa
@since 25/11/2026
@version 1212510
@return Character, lista no formato "A|F|J|M|N|O|S|V|X"
/*/
User Function ID64RZL()
Return ID64RZP(1) + "|" + ID64RZP(2) + "|" + ID64RZP(3)

/*/{Protheus.doc} ID64RAZ
Valida a matriz de Razão Especial (E1_XCODRAZ) x Tipo de Documento CAOA
(E1_XTPSAP) entre os dois títulos de um par:
- razão vazia e razões livres (FS_C012122, padrão "A") compensam entre si;
- razão MEMO (FS_C012123, padrão "F") compensa somente com razão livre
  informada (padrão "A"; razão vazia não serve) e nunca com documento DV;
- razões restritas (FS_C012124, padrão "J|M|N|O|S|V|X") compensam somente
  com a mesma razão e desde que um dos dois títulos seja DV;
- qualquer outra combinação é rejeitada.
Os tipos do ES_XID64 não chegam a esta validação (ficam fora da rotina)
@type function
@author Saulo Colpa
@since 25/11/2026
@version 1212510
@param cRaz1, Character, Razão Especial do título 1
@param cTpSap1, Character, Tipo Doc CAOA (E1_XTPSAP) do título 1
@param cRaz2, Character, Razão Especial do título 2
@param cTpSap2, Character, Tipo Doc CAOA do título 2
@param cTipo1, Character, tipo do título 1 (E1_TIPO), somente para a mensagem
@param cTipo2, Character, tipo do título 2 (E1_TIPO), somente para a mensagem
@return Character, vazio quando o par é válido; caso contrário o motivo da rejeição
/*/
User Function ID64RAZ(cRaz1, cTpSap1, cRaz2, cTpSap2, cTipo1, cTipo2)
	Local cMotivo := ""
	Local cLivres := "|" + ID64RZP(1) + "|"
	Local cMemo   := "|" + ID64RZP(2) + "|"
	Local cRestr  := "|" + ID64RZP(3) + "|"
	Local lLiv1   := .F.
	Local lLiv2   := .F.
	Local lLivA1  := .F.
	Local lLivA2  := .F.
	Local lMemo1  := .F.
	Local lMemo2  := .F.
	Local lRes1   := .F.
	Local lRes2   := .F.
	Local lDV1    := .F.
	Local lDV2    := .F.
	Local cDesc1  := ""
	Local cDesc2  := ""

	Default cTipo1 := "Título 1"
	Default cTipo2 := "Título 2"

	cRaz1   := Upper(AllTrim(cRaz1))
	cRaz2   := Upper(AllTrim(cRaz2))
	cTpSap1 := Upper(AllTrim(cTpSap1))
	cTpSap2 := Upper(AllTrim(cTpSap2))

	lLivA1 := !Empty(cRaz1) .And. ("|" + cRaz1 + "|") $ cLivres   // razão livre informada (ex.: A)
	lLivA2 := !Empty(cRaz2) .And. ("|" + cRaz2 + "|") $ cLivres
	lLiv1  := Empty(cRaz1) .Or. lLivA1                              // vazia ou livre
	lLiv2  := Empty(cRaz2) .Or. lLivA2
	lMemo1 := !Empty(cRaz1) .And. ("|" + cRaz1 + "|") $ cMemo
	lMemo2 := !Empty(cRaz2) .And. ("|" + cRaz2 + "|") $ cMemo
	lRes1  := !Empty(cRaz1) .And. ("|" + cRaz1 + "|") $ cRestr
	lRes2  := !Empty(cRaz2) .And. ("|" + cRaz2 + "|") $ cRestr
	lDV1   := cTpSap1 == "DV"
	lDV2   := cTpSap2 == "DV"
	cDesc1 := cTipo1 + " razão '" + cRaz1 + "'" + Iif(Empty(cTpSap1), "", " doc " + cTpSap1)
	cDesc2 := cTipo2 + " razão '" + cRaz2 + "'" + Iif(Empty(cTpSap2), "", " doc " + cTpSap2)

	Do Case
		// Razão fora de qualquer lista: não entra na rotina automática
		Case !(lLiv1 .Or. lMemo1 .Or. lRes1)
			cMotivo := "Razão Especial '" + cRaz1 + "' não prevista para compensação automática (" + cDesc1 + ")"
		Case !(lLiv2 .Or. lMemo2 .Or. lRes2)
			cMotivo := "Razão Especial '" + cRaz2 + "' não prevista para compensação automática (" + cDesc2 + ")"

		// Livre x livre (inclui vazio x vazio, vazio x A e A x A)
		Case lLiv1 .And. lLiv2
			cMotivo := ""

		// MEMO: somente com razão livre informada (razão vazia não serve) e nunca com documento DV
		Case lMemo1 .Or. lMemo2
			If lMemo1 .And. lMemo2
				cMotivo := "Razão Especial MEMO não compensa com MEMO (" + cDesc1 + " x " + cDesc2 + ")"
			ElseIf !((lMemo1 .And. lLivA2) .Or. (lMemo2 .And. lLivA1))
				cMotivo := "Razão Especial MEMO só compensa com razão " + StrTran(ID64RZP(1), "|", "/") + " (" + cDesc1 + " x " + cDesc2 + ")"
			ElseIf lDV1 .Or. lDV2
				cMotivo := "Razão Especial MEMO não compensa com documento DV (" + cDesc1 + " x " + cDesc2 + ")"
			EndIf

		// Restritas: mesma razão nos dois e um deles DV
		Case lRes1 .Or. lRes2
			If cRaz1 <> cRaz2
				cMotivo := "Razões Especiais diferentes (" + cDesc1 + " x " + cDesc2 + ")"
			ElseIf !(lDV1 .Or. lDV2)
				cMotivo := "Documento DV obrigatório ausente para a Razão Especial '" + cRaz1 + "' (" + cDesc1 + " x " + cDesc2 + ")"
			EndIf

		Otherwise
			cMotivo := "Combinação de Razão Especial não permitida (" + cDesc1 + " x " + cDesc2 + ")"
	EndCase

Return cMotivo

/*/{Protheus.doc} ID64TPD
Tipos de título de destino (débito) elegíveis para a compensação automática,
lidos do parâmetro FS_C012121 (separados por barra vertical). Usa a Private
definida pelo monitor quando existir; fora dele lê o parâmetro diretamente
@type function
@author Saulo Colpa
@since 03/11/2026
@version 1212510
@return Character, lista no formato "NF|FT|DP"
/*/
Static Function ID64TPD()
	Local cTpDest := ""

	If Type("_cTpDest") == "C" .And. !Empty(_cTpDest)
		cTpDest := _cTpDest
	Else
		cTpDest := SuperGetMv("FS_C012121", .F., "NF|FT|DP")
	EndIf
	cTpDest := Upper(AllTrim(cTpDest))
	If Empty(cTpDest)
		cTpDest := "NF|FT|DP"
	EndIf

Return cTpDest

/*/{Protheus.doc} ID64DST
Informa se o tipo do título é um dos tipos de destino parametrizados
@type function
@author Saulo Colpa
@since 03/11/2026
@version 1212510
@param cTipo, Character, tipo do título (E1_TIPO)
@param cTpDest, Character, lista de tipos de destino "NF|FT|DP"
@return Logical, .T. quando o tipo está na lista
/*/
Static Function ID64DST(cTipo, cTpDest)
Return ("|" + Upper(AllTrim(cTipo)) + "|") $ ("|" + cTpDest + "|")

/*/{Protheus.doc} ID64SLD
Lê o saldo de um título da SE1 diretamente do banco pelo RecNo, sem passar pelo
buffer da área (necessário para conferir o resultado após a transação)
@type function
@author Saulo Colpa
@since 29/09/2026
@version 1212510
@param nRec, Numeric, RecNo do título na SE1
@return Numeric, saldo do título; -1 se o registro não existir
/*/
Static Function ID64SLD(nRec)
	Local cAlias := GetNextAlias()
	Local cQuery := ""
	Local nSaldo := -1

	cQuery := "SELECT E1_SALDO FROM " + RetSqlName("SE1") + " WHERE R_E_C_N_O_ = " + cValToChar(nRec) + " AND D_E_L_E_T_ = ' '"
	cQuery := ChangeQuery(cQuery)

	DbUseArea(.T., "TOPCONN", TcGenQry(, , cQuery), cAlias, .F., .T.)
	If (cAlias)->(!Eof())
		nSaldo := (cAlias)->E1_SALDO
	EndIf
	(cAlias)->(DbCloseArea())

Return nSaldo

/*/{Protheus.doc} ID64LOG
Recupera o log automático (ExecAuto) gerado pelo MaIntBxCR em uma única linha
@type function
@author Saulo Colpa
@since 29/09/2026
@version 1212510
@return Character, texto do log limitado a 400 caracteres
/*/
Static Function ID64LOG()
	Local aLog  := {}
	Local cTxt  := ""
	Local nI    := 0

	aLog := GetAutoGRLog()
	For nI := 1 To Len(aLog)
		cTxt += AllTrim(StrTran(StrTran(aLog[nI], CRLF, " "), Chr(10), " ")) + " "
	Next nI
	cTxt := Left(AllTrim(cTxt), 400)

Return Iif(Empty(cTxt), "(log vazio)", cTxt)

/*/{Protheus.doc} ID64E5
Lista os movimentos de compensação (E5_MOTBX CMP) gravados na SE5 para os títulos informados
@type function
@author Joni
@since 02/12/2026
@version 1212510
@param aRecTit, Array, RecNos dos títulos na SE1
@return Array, RecNos dos movimentos na SE5
@history 02/12/2026, Joni, Chamado 001028 - origem dos movimentos da compensação feita pelo schedule
/*/
Static Function ID64E5(aRecTit)
	Local aArea   := GetArea()
	Local aAreaE1 := SE1->(GetArea())
	Local aRecE5  := {}
	Local cAlias  := ""
	Local cQuery  := ""
	Local nI      := 0

	For nI := 1 To Len(aRecTit)
		SE1->(DbGoto(aRecTit[nI]))
		cQuery := "SELECT R_E_C_N_O_ RECSE5 FROM " + RetSqlName("SE5") + ;
		          " WHERE E5_FILIAL = '" + xFilial("SE5") + "' AND E5_PREFIXO = '" + SE1->E1_PREFIXO + "'" + ;
		          " AND E5_NUMERO = '" + SE1->E1_NUM + "' AND E5_PARCELA = '" + SE1->E1_PARCELA + "'" + ;
		          " AND E5_TIPO = '" + SE1->E1_TIPO + "' AND E5_CLIFOR = '" + SE1->E1_CLIENTE + "'" + ;
		          " AND E5_LOJA = '" + SE1->E1_LOJA + "' AND E5_MOTBX = 'CMP' AND D_E_L_E_T_ = ' '"
		cAlias := MPSysOpenQuery(cQuery)
		While (cAlias)->(!Eof())
			aAdd(aRecE5, (cAlias)->RECSE5)
			(cAlias)->(DbSkip())
		EndDo
		(cAlias)->(DbCloseArea())
	Next nI

	RestArea(aAreaE1)
	RestArea(aArea)
Return aRecE5

/*/{Protheus.doc} ID64ORI
Grava a origem F0121201 (a mesma da compensação feita pelo monitor) nos movimentos novos da compensação
feita pelo schedule: E5_ORIGEM na SE5 e FK1_ORIGEM na FK1 ligada pelo E5_IDORIG. O padrão grava o FunName(),
que no job é "RPC". O SetFunName("F0121201") não serve: o gatilho do padrão na gravação (EvalTrigger >
EvalGeneric) executa a User Function com o nome do FunName(), e o U_F0121201 é a tela do monitor (no job
a compensação falha com "JOB threads doesn't support remote/visual components")
@type function
@author Joni
@since 02/12/2026
@version 1212510
@param aRecTit, Array, RecNos dos títulos compensados na SE1
@param aAntes, Array, RecNos da SE5 que já existiam antes da compensação
@return Nil
@history 02/12/2026, Joni, Chamado 001028 - origem dos movimentos da compensação feita pelo schedule
/*/
Static Function ID64ORI(aRecTit, aAntes)
	Local aArea   := GetArea()
	Local aAreaE5 := SE5->(GetArea())
	Local aRecE5  := ID64E5(aRecTit)
	Local cOrigem := "F0121201"
	Local cAlias  := ""
	Local nI      := 0

	DbSelectArea("FK1")
	For nI := 1 To Len(aRecE5)
		If aScan(aAntes, aRecE5[nI]) == 0
			SE5->(DbGoto(aRecE5[nI]))
			RecLock("SE5", .F.)
			SE5->E5_ORIGEM := cOrigem
			SE5->(MsUnlock())

			If AllTrim(SE5->E5_TABORI) == "FK1" .And. !Empty(SE5->E5_IDORIG)
				cAlias := MPSysOpenQuery("SELECT R_E_C_N_O_ RECFK1 FROM " + RetSqlName("FK1") + ;
				                         " WHERE FK1_FILIAL = '" + SE5->E5_FILIAL + "' AND FK1_IDFK1 = '" + SE5->E5_IDORIG + "' AND D_E_L_E_T_ = ' '")
				While (cAlias)->(!Eof())
					FK1->(DbGoto((cAlias)->RECFK1))
					RecLock("FK1", .F.)
					FK1->FK1_ORIGEM := cOrigem
					FK1->(MsUnlock())
					(cAlias)->(DbSkip())
				EndDo
				(cAlias)->(DbCloseArea())
			EndIf
		EndIf
	Next nI

	RestArea(aAreaE5)
	RestArea(aArea)
Return Nil

/*/{Protheus.doc} VerificaTituloExistente
Função auxiliar para verificar se um par de títulos já existe na tabela Z13
@type function
@author Fabio Favaretto
@since 23/04/2025
@version 1.0
@param cPrefixo1, Character, Prefixo do primeiro título
@param cNum1, Character, Número do primeiro título
@param cTipo1, Character, Tipo do primeiro título
@param cPrefixo2, Character, Prefixo do segundo título
@param cNum2, Character, Número do segundo título
@param cTipo2, Character, Tipo do segundo título
@return lExistente, Logical, .T. se o par já existe, .F. caso contrário
@description Verifica se um par específico de títulos já foi inserido na tabela Z13
             para evitar duplicações quando a busca é executada múltiplas vezes
/*/
Static Function VerificaTituloExistente(cPrefixo1, cNum1, cTipo1, cPrefixo2, cNum2, cTipo2)
	Local lExistente := .F.
	/* - tirar a validação de existência na Z13 - chamado 000104 - Edson Bella - 18/08/2025
	Local cTabFin := "TMPVERIF"

	BeginSql Alias cTabFin
		SELECT COUNT(*) AS TOTAL
		FROM %table:Z13% Z13
		WHERE Z13.D_E_L_E_T_ <> '*'
		  AND Z13.Z13_TPFIN = '1'
		  AND (
			(Z13.Z13_1PREFI = %exp:cPrefixo1% AND Z13.Z13_1NUM = %exp:cNum1% AND Z13.Z13_1TIPO = %exp:cTipo1% AND
			 Z13.Z13_2PREFI = %exp:cPrefixo2% AND Z13.Z13_2NUM = %exp:cNum2% AND Z13.Z13_2TIPO = %exp:cTipo2%)
			OR
			(Z13.Z13_1PREFI = %exp:cPrefixo2% AND Z13.Z13_1NUM = %exp:cNum2% AND Z13.Z13_1TIPO = %exp:cTipo2% AND
			 Z13.Z13_2PREFI = %exp:cPrefixo1% AND Z13.Z13_2NUM = %exp:cNum1% AND Z13.Z13_2TIPO = %exp:cTipo1%)
		  )
	EndSql

	If (cTabFin)->TOTAL > 0
		lExistente := .T.
	EndIf

	(cTabFin)->(DbCloseArea())
	fim chamado 000104 */
Return lExistente

/*/{Protheus.doc} ID64MIT7
Função para reprocessar registros com erro (status "2") na tabela Z13
@type function
@author Fabio Favaretto
@since 23/04/2025
@version 1.0
@return Nil, Não retorna valor
@example U_ID64MIT7()
@see ID64MIT4, ID64MIT5
@description Busca registros com status "Erro" (2) na tabela Z13 e tenta reprocessar
             a compensação entre títulos RA/NCC e NF chamando a função ID64MIT5
@history 09/12/2026, Joni, Chamado 001053 (GAP 212 v2) - ignora as linhas da compensação por chave (Z13_MODAL = C)
/*/
User Function ID64MIT7()
	Local cTabFin  := "TMPSZ13"
	Local cIdProcess, cCliente, cLoja, cPrefixo1, cNum1, cParcela1, cTipo1, cPrefixo2, cNum2, cParcela2, cTipo2, nSaldoComp
	Local nRecNoZ13
	Local nRegistrosProcessados := 0
	Local nRegistrosSucesso := 0
	Local nRegistrosErro := 0
	Local cFiltMod := ID64CHM() // linhas da compensação por chave ficam fora do reprocessamento por par - GAP 212 v2 - Chamado 001053

	// Confirma se o usuário deseja reprocessar os erros
	If !MsgYesNo("Deseja reprocessar todos os registros com erro?", "Reprocessar Erros")
		Return
	EndIf

	BeginSql Alias cTabFin
	SELECT
		Z13_FILIAL,
		Z13_ID,
		Z13_1CLIEN,
		Z13_1LOJA,
		Z13_1PREFI,
		Z13_1NUM,
		Z13_1PARCE,
		Z13_1TIPO,
		Z13_2PREFI,
		Z13_2NUM,
		Z13_2PARCE,
		Z13_2TIPO,
		Z13_1SALDO,
		R_E_C_N_O_ AS NRECNOZ13,
		Z13_REC1,
		Z13_REC2
	FROM %table:Z13% Z13
	WHERE Z13_TPFIN = '1'
	  AND Z13_STATUS = '2'
	  AND D_E_L_E_T_ <> '*'
	  %Exp:cFiltMod%
	ORDER BY
		Z13_FILIAL,
		R_E_C_N_O_
	EndSql

	// Verifica se há registros com erro
	If (cTabFin)->(EOF())
		MsgInfo("Não há registros com erro para reprocessar.", "Reprocessar Erros")
		(cTabFin)->(DbCloseArea())
		Return
	EndIf

	// Processa os resultados da consulta
	While (cTabFin)->(!EOF())
		nRegistrosProcessados++

		// Atribui os valores dos campos às variáveis
		cFil		:= (cTabFin)->Z13_FILIAL
		cIdProcess := (cTabFin)->Z13_ID
		cCliente := (cTabFin)->Z13_1CLIEN
		cLoja := (cTabFin)->Z13_1LOJA
		cPrefixo1 := (cTabFin)->Z13_1PREFI
		cNum1 := (cTabFin)->Z13_1NUM
		cParcela1 := (cTabFin)->Z13_1PARCE
		cTipo1 := (cTabFin)->Z13_1TIPO
		cPrefixo2 := (cTabFin)->Z13_2PREFI
		cNum2 := (cTabFin)->Z13_2NUM
		cParcela2 := (cTabFin)->Z13_2PARCE
		cTipo2 := (cTabFin)->Z13_2TIPO
		nSaldoComp := (cTabFin)->Z13_1SALDO
		nRecNoZ13 := (cTabFin)->NRECNOZ13
		nRec1NoSE1 := (cTabFin)->Z13_REC1
		nRec2NoSE1 := (cTabFin)->Z13_REC2

		// Atualiza o status para "Aguardando" antes de reprocessar
		DbSelectArea('Z13')
		Z13->(DbGoto(nRecNoZ13))
		RecLock('Z13', .F.)
		Z13->Z13_STATUS := "3"
		Z13->Z13_LOG := "Reprocessamento iniciado - " + DToc(Date()) + " - " + Time()
		Z13->(MsUnlock())

		// Chama a função de compensação
		U_ID64MIT5(cIdProcess, cCliente, cLoja, cPrefixo1, cNum1, cParcela1, cTipo1, cPrefixo2, cNum2, cParcela2, cTipo2, nSaldoComp, nRecNoZ13,cFil,nRec1NoSE1,nRec2NoSE1)

		// Verifica o resultado do processamento
		DbSelectArea('Z13')
		Z13->(DbGoto(nRecNoZ13))
		If Z13->Z13_STATUS == "1"
			nRegistrosSucesso++
		Else
			nRegistrosErro++
		EndIf

		(cTabFin)->(DbSkip())
	Enddo

	(cTabFin)->(DbCloseArea())

	// Exibe relatório final
	MsgInfo("Reprocessamento concluído!" + CRLF + CRLF + ;
		"Registros processados: " + AllTrim(Str(nRegistrosProcessados)) + CRLF + ;
		"Sucessos: " + AllTrim(Str(nRegistrosSucesso)) + CRLF + ;
		"Erros: " + AllTrim(Str(nRegistrosErro)), ;
		"Reprocessar Erros")

Return

/*
==========================================================================================================================
 GAP 212 v2 (antigo ID064) - Compensação automática por Chave de Compensação - MIT031 v1.0 - Chamado 001053
 Roda ANTES da lógica por Atribuição, no mesmo processamento (F0121212), só com FS_CHVCOMP ligado e o dicionário
 presente (E1_XCHVCMP e campos novos da Z13). Desligado, ausente ou sem dicionário: nada aqui é executado e a
 lógica por Atribuição segue idêntica.
 Linhas da Z13 desta modalidade: Z13_MODAL = "C", Z13_CHAVE = chave, Z13_LOTE = tentativa, Z13_EVENTO:
   M = movimento de compensação (situação 1, oculta)    D = divergência do grupo (situação 2)
   E = erro com reversão confirmada (situação 2)        I = integridade não confirmada (situação 2, bloqueia)
   A = aguardando, títulos em uso (situação 3)           K = manutenção da chave (situação 1, auditoria)
   R = movimento estornado (situação 1, chave limpa)
==========================================================================================================================
*/

/*/{Protheus.doc} ID64CHP
Informa se a compensação por chave está ativa: parâmetro FS_CHVCOMP ligado (padrão .F., inclusive se ausente) e
dicionário presente (E1_XCHVCMP na SE1 e os campos novos da Z13). Consultado a cada ciclo
@type user function
@author Joni
@since 09/12/2026
@version 12.1.2510
@return Logical, .T. quando a modalidade por chave pode ser executada
@history 09/12/2026, Joni, Chamado 001053 - GAP 212 v2, compensação por Chave de Compensação (MIT031 v1.0)
/*/
User Function ID64CHP()
	Local aArea := GetArea()
	Local lRet  := SuperGetMv("FS_CHVCOMP", .F., .F.)

	If ValType(lRet) <> "L"
		lRet := .F.
	EndIf

	If lRet
		lRet := ID64CHD()
	EndIf

	RestArea(aArea)
Return lRet

/*/{Protheus.doc} ID64CHD
Dicionário da compensação por chave presente (campo da SE1 e campos novos da Z13)
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@return Logical, .T. quando todos os campos existem
/*/
Static Function ID64CHD()
	Local aArea := GetArea()
	Local lRet  := .F.

	DbSelectArea("SE1")
	lRet := SE1->(FieldPos("E1_XCHVCMP")) > 0
	If lRet
		DbSelectArea("Z13")
		lRet := Z13->(FieldPos("Z13_MODAL")) > 0 .And. Z13->(FieldPos("Z13_CHAVE")) > 0 .And. ;
		        Z13->(FieldPos("Z13_LOTE")) > 0 .And. Z13->(FieldPos("Z13_EVENTO")) > 0 .And. ;
		        Z13->(FieldPos("Z13_VLCMP")) > 0 .And. Z13->(FieldPos("Z13_E5CR")) > 0 .And. Z13->(FieldPos("Z13_E5DB")) > 0
	EndIf

	RestArea(aArea)
Return lRet

/*/{Protheus.doc} ID64CHM
Trecho de filtro (BeginSql) que deixa fora as linhas da compensação por chave. Sem o campo Z13_MODAL no
dicionário devolve uma condição neutra, para a lógica por Atribuição continuar igual antes do update
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@return Character, expressão para %Exp:%
/*/
Static Function ID64CHM()
	Local aArea := GetArea()
	Local cRet  := "% AND 1 = 1 %"

	DbSelectArea("Z13")
	If Z13->(FieldPos("Z13_MODAL")) > 0
		cRet := "% AND Z13_MODAL <> 'C' %"
	EndIf

	RestArea(aArea)
Return cRet

/*/{Protheus.doc} ID64CHV
Motor da compensação por Chave de Compensação (GAP 212 v2). Para cada chave com títulos de saldo: carrega TODOS os
títulos ativos do grupo antes de qualquer filtro, valida o grupo inteiro (qualquer impedimento aborta o grupo, sem
dividir), trava os títulos, distribui os créditos (emissão mais antiga primeiro) entre os débitos (menor saldo
primeiro) e compensa pela rotina padrão (MaIntBxCR caso 3, a mesma da FINA330) numa única transação por grupo.
Falha no meio desfaz o grupo inteiro; depois do commit os saldos são relidos do banco e conferidos.
O que não é compensado aqui segue para a lógica por Atribuição, que roda depois sem mudança.
Antes dos grupos, concilia os estornos das compensações por chave (limpa a chave dos títulos envolvidos).
Usa as Privates _aChvBlq (títulos bloqueados por integridade) e _aChvDeal (envio DealerNet depois do commit)
@type user function
@author Joni
@since 09/12/2026
@version 12.1.2510
@return Array, {grupos compensados, movimentos, divergências, erros, estornos conciliados, tempos por fase (texto)}
@history 09/12/2026, Joni, Chamado 001053 - GAP 212 v2, compensação por Chave de Compensação (MIT031 v1.0)
@history 12/12/2026, Joni, Chamado 001053 - desempenho: a SE1 é lida uma vez só por execução (todas as chaves num
         único SELECT, agrupadas em memória) em vez de uma leitura da tabela inteira por chave; tempo de cada fase
         (seleção, validação, preparo, MaIntBxCR, gravação/conferência, DealerNet) no console do Schedule e no
         resumo de tempos do monitor
/*/
User Function ID64CHV()
	Local aArea   := GetArea()
	Local aRes    := {0, 0, 0, 0, 0, ""}
	Local aChaves := {}
	Local cRodada := ""
	Local nI      := 0
	Local aGrp    := {}
	Local cMotivo := ""
	Local aExec   := {}
	Local cTpDeb  := ""
	Local nIni    := 0
	Local nIniGrp := 0
	Local aTempo  := {0, 0, 0, 0, 0, 0} // seleção, validação, preparo, MaIntBxCR, gravação/conferência, DealerNet
	Local nMovTot := 0
	Local aBlqInt := {}

	If !U_ID64CHP()
		RestArea(aArea)
		Return aRes
	EndIf

	If Type("_aChvBlq") <> "A"
		Private _aChvBlq := {}
	EndIf

	cRodada := DToS(Date()) + StrTran(Time(), ":", "")
	cTpDeb  := ID64CHT()

	// 1) Estornos: limpa a chave dos títulos de compensação por chave estornada (antes de montar os grupos)
	nIni    := Seconds()
	aRes[5] := ID64CHE()

	// 2) Chaves com títulos de saldo e seus grupos: uma leitura só da SE1 para todas as chaves
	aChaves := ID64CHL()
	// Chaves paradas por integridade não confirmada: uma consulta só na Z13 (antes era uma por chave)
	aBlqInt := ID64CHI()
	aTempo[1] += ID64SEG(nIni)
	ID64TLG("seleção: " + cValToChar(Len(aChaves)) + " chave(s) com saldo, estornos conciliados " + cValToChar(aRes[5]) + ;
	        " - " + ID64TFM(aTempo[1]) + " s")

	For nI := 1 To Len(aChaves)
		nIniGrp := Seconds()
		nIni    := Seconds()
		// Integridade não confirmada em tentativa anterior: a chave fica parada até a regularização
		If aScan(aBlqInt, {|x| x == AllTrim(aChaves[nI][1])}) > 0
			ID64CHQ(aChaves[nI][1])
			aTempo[2] += ID64SEG(nIni)
			Loop
		EndIf

		aGrp    := aChaves[nI][2]
		cMotivo := ""

		// Só créditos ou só débitos: não há o que compensar por chave e não gera ocorrência
		If !ID64CHS(aGrp, cTpDeb)
			aTempo[2] += ID64SEG(nIni)
			Loop
		EndIf

		cMotivo := ID64CHK(aGrp, cTpDeb)
		aTempo[2] += ID64SEG(nIni)
		If !Empty(cMotivo)
			nIni := Seconds()
			ID64CHO(aChaves[nI][1], cRodada + "-" + StrZero(nI, 4), "D", "2", "Divergência - grupo não compensado por chave: " + cMotivo, aGrp)
			aTempo[5] += ID64SEG(nIni)
			aRes[3]++
			Loop
		EndIf

		aExec := ID64CHX(aChaves[nI][1], cRodada + "-" + StrZero(nI, 4), aGrp)
		Do Case
			Case aExec[1] == "OK"
				aRes[1]++
				aRes[2] += aExec[2]
			Case aExec[1] == "ERRO"
				aRes[4]++
		EndCase
		// Tempos do grupo: {preparo, MaIntBxCR, gravação/conferência, DealerNet, operações}
		aTempo[3] += aExec[3][1]
		aTempo[4] += aExec[3][2]
		aTempo[5] += aExec[3][3]
		aTempo[6] += aExec[3][4]
		nMovTot   += aExec[3][5]
		ID64TLG("chave " + AllTrim(aChaves[nI][1]) + " (" + aExec[1] + "): " + cValToChar(Len(aGrp)) + " título(s), " + ;
		        cValToChar(aExec[3][5]) + " operação(ões) - preparo " + ID64TFM(aExec[3][1]) + " s | MaIntBxCR " + ID64TFM(aExec[3][2]) + ;
		        " s | gravação/conferência " + ID64TFM(aExec[3][3]) + " s | DealerNet " + ID64TFM(aExec[3][4]) + " s | grupo " + ;
		        ID64TFM(ID64SEG(nIniGrp)) + " s")
	Next nI

	// 3) Ocorrências abertas de chaves que não voltaram a ser avaliadas nesta rodada (chave limpa, grupo liquidado)
	nIni := Seconds()
	ID64CHF(cRodada)
	aTempo[5] += ID64SEG(nIni)

	aRes[6] := "seleção " + ID64TFM(aTempo[1]) + " s, validação " + ID64TFM(aTempo[2]) + " s, preparo " + ID64TFM(aTempo[3]) + ;
	           " s, MaIntBxCR " + ID64TFM(aTempo[4]) + " s (" + cValToChar(nMovTot) + " operação(ões)), gravação/conferência " + ;
	           ID64TFM(aTempo[5]) + " s, DealerNet " + ID64TFM(aTempo[6]) + " s"
	ID64TLG("total por fase: " + aRes[6])

	RestArea(aArea)
Return aRes

/*/{Protheus.doc} ID64SEG
Segundos decorridos desde nIni (Seconds()), tratando a virada da meia-noite
@type static function
@author Joni
@since 12/12/2026
@version 12.1.2510
@param nIni, Numeric, Seconds() do início
@return Numeric, segundos
/*/
Static Function ID64SEG(nIni)
	Local nSeg := Seconds() - nIni

	If nSeg < 0
		nSeg += 86400
	EndIf

Return nSeg

/*/{Protheus.doc} ID64TFM
Segundos formatados com duas casas (vírgula decimal)
@type static function
@author Joni
@since 12/12/2026
@version 12.1.2510
@param nSeg, Numeric, segundos
@return Character, texto
/*/
Static Function ID64TFM(nSeg)
Return StrTran(AllTrim(Str(nSeg, 12, 2)), ".", ",")

/*/{Protheus.doc} ID64TLG
Linha de tempo da compensação por chave no console do servidor (Schedule)
@type static function
@author Joni
@since 12/12/2026
@version 12.1.2510
@param cTxt, Character, texto
@return Nil
/*/
Static Function ID64TLG(cTxt)
	ConOut("[ID64CHV] " + DToC(Date()) + " " + Time() + " " + cTxt)
Return Nil

/*/{Protheus.doc} ID64CHT
Tipos de débito da compensação por chave: os do FS_C012121, nunca RA nem NCC (MIT031 item 5 e DF02)
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@return Character, lista no formato "|NF|FT|DP|"
/*/
Static Function ID64CHT()
	Local aTp  := StrTokArr(ID64TPD(), "|")
	Local cRet := "|"
	Local nI   := 0

	For nI := 1 To Len(aTp)
		If !Empty(aTp[nI]) .And. !ID64CRD(aTp[nI])
			cRet += AllTrim(aTp[nI]) + "|"
		EndIf
	Next nI

Return cRet

/*/{Protheus.doc} ID64CHL
Chaves de compensação com pelo menos um título ativo de saldo e, de cada uma, TODOS os títulos ativos com saldo, antes
de qualquer filtro (VT02): nada some do grupo por estar em borderô, workflow ou ter tipo não admitido - isso é
validado depois e aborta o grupo inteiro. Títulos de abatimento/retenção (tipo terminado em "-") não entram no grupo
(a rotina padrão os trata junto com o título principal, resposta 4 do Éder), mas a chave que só tem esses títulos
continua na lista, como antes. Uma leitura só da SE1 para todas as chaves (antes era uma leitura da tabela inteira por
chave); a condição E1_XCHVCMP > ' ' usa o índice E1_FILIAL+E1_XCHVCMP quando ele existir
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@return Array, {{chave (C 20), títulos do grupo}}; títulos {recno, filial, prefixo, número, parcela, tipo, cliente,
        loja, nome, emissão, vencimento, vencimento real, valor, saldo, moeda, borderô, status aprovação, filial de
        origem, valor disponível em R$ apurado pela rotina padrão (preenchido no ID64CHX)}
@history 12/12/2026, Joni, Chamado 001053 - desempenho: junta a lista de chaves (ID64CHL) e a carga do grupo
         (ID64CHG, uma leitura da SE1 por chave) num único SELECT ordenado por chave e RecNo
/*/
Static Function ID64CHL()
	Local aRet   := {}
	Local cAlias := ""
	Local cQuery := ""
	Local cChave := ""
	Local nPos   := 0

	cQuery := "SELECT E1.E1_XCHVCMP CHAVE, E1.R_E_C_N_O_ REC, E1.E1_FILIAL, E1.E1_PREFIXO, E1.E1_NUM, E1.E1_PARCELA, E1.E1_TIPO, "
	cQuery += "E1.E1_CLIENTE, E1.E1_LOJA, E1.E1_NOMCLI, E1.E1_EMISSAO, E1.E1_VENCTO, E1.E1_VENCREA, E1.E1_VALOR, E1.E1_SALDO, "
	cQuery += "E1.E1_MOEDA, E1.E1_NUMBOR, E1.E1_XSTAPRO, E1.E1_FILORIG "
	cQuery += "FROM " + RetSqlName("SE1") + " E1 "
	cQuery += "WHERE E1.E1_XCHVCMP > ' ' AND E1.E1_SALDO > 0 AND E1.D_E_L_E_T_ = ' ' "
	cQuery += "ORDER BY E1.E1_XCHVCMP, E1.R_E_C_N_O_"
	cAlias := MPSysOpenQuery(cQuery)
	While (cAlias)->(!Eof())
		If !Empty((cAlias)->CHAVE)
			If !((cAlias)->CHAVE == cChave)
				cChave := (cAlias)->CHAVE
				aAdd(aRet, {cChave, {}})
				nPos := Len(aRet)
			EndIf
			If Right(AllTrim((cAlias)->E1_TIPO), 1) <> "-"
				aAdd(aRet[nPos][2], {(cAlias)->REC, (cAlias)->E1_FILIAL, (cAlias)->E1_PREFIXO, (cAlias)->E1_NUM, (cAlias)->E1_PARCELA, ;
				                     AllTrim((cAlias)->E1_TIPO), (cAlias)->E1_CLIENTE, (cAlias)->E1_LOJA, (cAlias)->E1_NOMCLI, ;
				                     SToD((cAlias)->E1_EMISSAO), SToD((cAlias)->E1_VENCTO), SToD((cAlias)->E1_VENCREA), ;
				                     (cAlias)->E1_VALOR, (cAlias)->E1_SALDO, (cAlias)->E1_MOEDA, AllTrim((cAlias)->E1_NUMBOR), ;
				                     AllTrim((cAlias)->E1_XSTAPRO), (cAlias)->E1_FILORIG, 0})
			EndIf
		EndIf
		(cAlias)->(DbSkip())
	EndDo
	(cAlias)->(DbCloseArea())

Return aRet

/*/{Protheus.doc} ID64CHS
O grupo tem os dois lados: pelo menos um crédito (RA/NCC) e um débito do FS_C012121
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@param aGrp, Array, títulos do grupo (ID64CHG)
@param cTpDeb, Character, tipos de débito "|NF|FT|DP|"
@return Logical, .T. quando há crédito e débito
/*/
Static Function ID64CHS(aGrp, cTpDeb)
	Local lCred := .F.
	Local lDeb  := .F.
	Local nI    := 0

	For nI := 1 To Len(aGrp)
		If ID64CRD(aGrp[nI][6])
			lCred := .T.
		ElseIf ("|" + aGrp[nI][6] + "|") $ cTpDeb
			lDeb := .T.
		EndIf
	Next nI

Return lCred .And. lDeb

/*/{Protheus.doc} ID64CRD
Tipo de crédito da compensação por chave (RA ou NCC), comparado pelo tipo inteiro (não por pedaço do texto)
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@param cTipo, Character, tipo do título (sem espaços)
@return Logical, .T. quando é RA ou NCC
/*/
Static Function ID64CRD(cTipo)
Return ("|" + AllTrim(cTipo) + "|") $ "|RA|NCC|"

/*/{Protheus.doc} ID64CHK
Valida o grupo inteiro (VT01/VT02/VT05/VT08). Qualquer impedimento aborta TODO o grupo; o texto volta com todos os
motivos. Regras: tipos admitidos (RA/NCC e FS_C012121), borderô, workflow CAOA (E1_XSTAPRO) e, para título em
moeda estrangeira, taxa da moeda cadastrada na data da compensação (sem ela a rotina padrão não converte o valor).
Filial, filial de origem, cliente/loja e moeda NÃO restringem o grupo: quem decide o que pode ser compensado é a
rotina padrão (MaIntBxCR, a mesma da FINA330) pela parametrização vigente; se ela recusar, a tentativa é desfeita
por inteiro e a mensagem do padrão vai para o monitor (resposta 1 do Éder). Abatimentos e retenções também não
restringem: os valores são os apurados pela rotina padrão (resposta 4 do Éder)
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@param aGrp, Array, títulos do grupo (ID64CHG)
@param cTpDeb, Character, tipos de débito "|NF|FT|DP|"
@return Character, motivos separados por " | "; vazio quando o grupo pode ser compensado
@history 09/12/2026, Joni, Chamado 001053 v2 - retiradas as travas de filial, filial de origem, cliente/loja, moeda 1
         e abatimento/retenção (respostas 1 e 4 do Éder); incluída a conferência da taxa da moeda estrangeira
/*/
Static Function ID64CHK(aGrp, cTpDeb)
	Local cMot := ""
	Local nI   := 0
	Local cTit := ""

	For nI := 1 To Len(aGrp)
		cTit := ID64CHN(aGrp[nI])
		If !ID64CRD(aGrp[nI][6]) .And. !(("|" + aGrp[nI][6] + "|") $ cTpDeb)
			cMot += Iif(Empty(cMot), "", " | ") + cTit + " tipo não admitido na compensação por chave (créditos RA/NCC; débitos do FS_C012121)"
		EndIf
		If !Empty(aGrp[nI][16])
			cMot += Iif(Empty(cMot), "", " | ") + cTit + " no borderô " + aGrp[nI][16]
		EndIf
		// Workflow CAOA: P=Aprovação, R=Reprovado, J=Questionado impedem; A=Aprovado ou vazio seguem (domínio a confirmar)
		If !Empty(aGrp[nI][17]) .And. aGrp[nI][17] <> "A"
			cMot += Iif(Empty(cMot), "", " | ") + cTit + " em workflow de aprovação (situação " + aGrp[nI][17] + ")"
		EndIf
	Next nI

	// Moeda estrangeira: a taxa do dia da compensação precisa existir no cadastro de moedas (como na FINA330)
	cMot += ID64CHY(aGrp, Iif(Empty(cMot), "", " | "))

Return cMot

/*/{Protheus.doc} ID64CHY
Confere, para os títulos do grupo em moeda estrangeira, se o cadastro de moedas (SM2) tem a taxa em todas as datas
em que o grupo pode ser compensado (a data de cada par crédito x débito, regra do ID64CHJ). A rotina padrão converte
o valor pela taxa do dia (a mesma que a FINA330 traz na tela); sem taxa, a conversão não tem base
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@param aGrp, Array, títulos do grupo (ID64CHG)
@param cSep, Character, separador a pôr antes do primeiro motivo
@return Character, motivos (vazio quando há taxa ou o grupo é todo em moeda 1)
/*/
Static Function ID64CHY(aGrp, cSep)
	Local cMot     := ""
	Local aMoedas  := {}
	Local aDatas   := {}
	Local nI       := 0
	Local nJ       := 0
	Local dData    := CToD("")
	Local dDataFin := SuperGetMv("MV_DATAFIN", .F., CToD(""))
	Local dUlMes   := SuperGetMv("MV_ULMES", .F., CToD(""))

	For nI := 1 To Len(aGrp)
		If aGrp[nI][15] > 1 .And. aScan(aMoedas, aGrp[nI][15]) == 0
			aAdd(aMoedas, aGrp[nI][15])
		EndIf
	Next nI
	If Empty(aMoedas)
		Return ""
	EndIf

	For nI := 1 To Len(aGrp)
		If ID64CRD(aGrp[nI][6])
			For nJ := 1 To Len(aGrp)
				If !ID64CRD(aGrp[nJ][6])
					dData := ID64CHJ(aGrp[nI][10], aGrp[nJ][10], dDataBase, dDataFin, dUlMes)
					If aScan(aDatas, dData) == 0
						aAdd(aDatas, dData)
					EndIf
				EndIf
			Next nJ
		EndIf
	Next nI

	For nI := 1 To Len(aMoedas)
		For nJ := 1 To Len(aDatas)
			If RecMoeda(aDatas[nJ], aMoedas[nI]) <= 0
				cMot += Iif(Empty(cMot), cSep, " | ") + "moeda " + cValToChar(aMoedas[nI]) + " sem taxa em " + DToC(aDatas[nJ]) + ;
				        " no cadastro de moedas (a compensação converte o valor pela taxa do dia)"
			EndIf
		Next nJ
	Next nI

Return cMot

/*/{Protheus.doc} ID64CHJ
Data da compensação de um par crédito x débito: a data do servidor (Date()), mesma regra do ID64MIT5.
Chamado 001082 - 18/12/2026: antes era a maior emissão dos dois (período fechado ou futura = data base).
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@param dEmisC, Date, emissão do crédito
@param dEmisD, Date, emissão do débito
@param dDtBase, Date, data base do processamento
@param dDataFin, Date, MV_DATAFIN
@param dUlMes, Date, MV_ULMES
@return Date, data da compensação
/*/
Static Function ID64CHJ(dEmisC, dEmisD, dDtBase, dDataFin, dUlMes)
	// Chamado 001082 - 18/12/2026: data do servidor; os parâmetros ficam para não mudar as chamadas
	Local dRet := Date()

Return dRet

/*/{Protheus.doc} ID64TXM
Taxas das moedas estrangeiras do grupo na data, no formato que a MaIntBxCR recebe ({moeda, taxa}); é a taxa do dia
do cadastro de moedas, a mesma que a FINA330 propõe na tela
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@param dData, Date, data da compensação
@param aGrp, Array, títulos do grupo (ID64CHG)
@return Array, {{moeda, taxa}, ...} (vazio quando o grupo é todo em moeda 1)
/*/
Static Function ID64TXM(dData, aGrp)
	Local aRet := {}
	Local nI   := 0

	For nI := 1 To Len(aGrp)
		If aGrp[nI][15] > 1 .And. aScan(aRet, {|x| x[1] == aGrp[nI][15]}) == 0
			aAdd(aRet, {aGrp[nI][15], RecMoeda(dData, aGrp[nI][15])})
		EndIf
	Next nI

Return aRet

/*/{Protheus.doc} ID64CHB
Valor disponível do título para a compensação, em moeda 1, apurado pela própria rotina padrão (FaVlAtuCr, a mesma
função que a MaIntBxCR usa na compensação): saldo menos abatimentos/retenções, mais acréscimos, juros e multa,
menos descontos, convertido pela taxa informada. Nenhum cálculo próprio de imposto ou abatimento
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@param nRec, Numeric, RecNo do título na SE1
@param dData, Date, data da compensação
@param aTx, Array, taxas ({moeda, taxa}) - ID64TXM
@return Numeric, valor disponível em moeda 1 (0 quando não há o que compensar)
/*/
Static Function ID64CHB(nRec, dData, aTx)
	Local aAreaE1 := SE1->(GetArea())
	Local dBkp    := dDataBase
	Local aVal    := {}
	Local nRet    := 0

	SE1->(DbGoto(nRec))
	If SE1->(!Eof()) .And. SE1->E1_SALDO > 0
		dDataBase := dData
		aVal      := FaVlAtuCr("SE1", dData, , , SE1->E1_FILIAL, , 0, aTx)
		nRet      := Max(Round(aVal[12], 2), 0)
		dDataBase := dBkp
	EndIf

	RestArea(aAreaE1)
Return nRet

/*/{Protheus.doc} ID64CHH
Filial de origem do título (E1_FILORIG; vazia, a própria filial), a mesma regra do ID64MIT5
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@param aTit, Array, título do grupo
@return Character, filial
/*/
Static Function ID64CHH(aTit)
Return Iif(Empty(aTit[18]), aTit[2], aTit[18])

/*/{Protheus.doc} ID64CHN
Identificação do título para log
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@param aTit, Array, título do grupo
@return Character, "TIPO PREFIXO/NÚMERO-PARCELA"
/*/
Static Function ID64CHN(aTit)
Return aTit[6] + " " + AllTrim(aTit[3]) + "/" + AllTrim(aTit[4]) + Iif(Empty(aTit[5]), "", "-" + AllTrim(aTit[5]))

/*/{Protheus.doc} ID64CHX
Executa um grupo válido: trava os títulos sem esperar, revalida depois da trava, apura o valor disponível de cada
título pela rotina padrão (ID64CHB/FaVlAtuCr, em moeda 1), ordena (créditos por emissão, vencimento real e
identificação; débitos pelo menor valor disponível, vencimento real, emissão e identificação) e compensa tudo numa
transação pela MaIntBxCR (caso 3, a mesma da FINA330, valor parcial por operação): cada débito consome os créditos na
ordem; a cada operação o valor é reapurado pela rotina padrão na data da compensação (abatimentos, retenções e taxa
da moeda como o padrão calcula). Falha ou recusa do padrão em qualquer operação desfaz o grupo inteiro
(DisarmTransaction) e a mensagem do padrão vai para o monitor. Depois do End Transaction relê os saldos do banco e
confere: igual ao gravado na transação = sucesso (linhas M ocultas, DealerNet enviado); igual ao início = reversão
confirmada (Erro, títulos seguem para a Atribuição); diferente dos dois = integridade não confirmada (Erro I,
títulos bloqueados)
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@param cChave, Character, chave
@param cLote, Character, identificador da tentativa
@param aGrp, Array, títulos do grupo (ID64CHG)
@return Array, {"OK"|"ERRO"|"AGUARD", movimentos}
@history 09/12/2026, Joni, Chamado 001053 v2 - valores apurados pela rotina padrão (abatimentos, retenções, moeda
         estrangeira com a taxa do dia) e filial de origem de cada débito (respostas 1 e 4 do Éder)
/*/
Static Function ID64CHX(cChave, cLote, aGrp)
	Local aCred    := {}
	Local aDeb     := {}
	Local aPlano   := {}
	Local aLock    := {}
	Local aE5Antes := {}
	Local aRecs    := {}
	Local aSldIni  := {}
	Local aSldFim  := {}
	Local aMovE5   := {}
	Local aDeal    := {}
	Local aTx      := {}
	Local nI       := 0
	Local nJ       := 0
	Local nVal     := 0
	Local nSldC    := 0
	Local nSldD    := 0
	Local nDispC   := 0
	Local nDispD   := 0
	Local nNovoC   := 0
	Local nNovoD   := 0
	Local nLido    := 0
	Local lOk      := .T.
	Local lTrava   := .T.
	Local lPlano   := .T.
	Local lInicio  := .T.
	Local cMotivo  := ""
	Local cRet     := "OK"
	Local cDiag    := ""
	Local dDtBase  := dDataBase
	Local cFilBkp  := cFilAnt
	Local dDataFin := SuperGetMv("MV_DATAFIN", .F., CToD(""))
	Local dUlMes   := SuperGetMv("MV_ULMES", .F., CToD(""))
	Local dDtComp  := CToD("")
	Local nIni0    := Seconds()
	Local nIni     := 0
	Local aT       := {0, 0, 0, 0, 0} // preparo, MaIntBxCR, gravação/conferência, DealerNet, operações
	Local nIniTr   := 0
	Local lMaInt   := .F.

	Private lMsErroAuto    := .F.
	Private lMsHelpAuto    := .T.
	Private lAutoErrNoFile := .T.
	Private _aChvDeal      := {} // FA330SE1: título DealerNet liquidado é anotado aqui e enviado só depois do commit conferido

	// Trava todos os títulos antes da primeira operação (sem esperar: título em uso deixa o grupo para a próxima rodada)
	For nI := 1 To Len(aGrp)
		SE1->(DbGoto(aGrp[nI][1]))
		If SE1->(Eof()) .Or. SE1->(Deleted()) .Or. !SE1->(SimpleLock())
			lTrava := .F.
			Exit
		EndIf
		aAdd(aLock, aGrp[nI][1])
		// Revalidação depois da trava: o título mudou desde a leitura (saldo, borderô, workflow ou chave)?
		If SE1->E1_SALDO <> aGrp[nI][14] .Or. !Empty(SE1->E1_NUMBOR) .Or. ;
		   (!Empty(SE1->E1_XSTAPRO) .And. SE1->E1_XSTAPRO <> "A") .Or. SE1->E1_XCHVCMP <> cChave
			lTrava := .F.
			Exit
		EndIf
	Next nI

	If !lTrava
		ID64CHU(aLock)
		aT[1] := ID64SEG(nIni0)
		nIni  := Seconds()
		ID64CHO(cChave, cLote, "A", "3", "Aguardando - títulos da chave em uso ou alterados durante a avaliação; nova tentativa na próxima execução", aGrp)
		aT[3] := ID64SEG(nIni)
		Return {"AGUARD", 0, aT}
	EndIf

	// Valor disponível de cada título na data base, apurado pela rotina padrão (para a ordem dos débitos)
	aTx := ID64TXM(dDtBase, aGrp)
	For nI := 1 To Len(aGrp)
		aGrp[nI][19] := ID64CHB(aGrp[nI][1], dDtBase, aTx)
	Next nI

	// Créditos e débitos
	For nI := 1 To Len(aGrp)
		If ID64CRD(aGrp[nI][6])
			aAdd(aCred, aClone(aGrp[nI]))
		Else
			aAdd(aDeb, aClone(aGrp[nI]))
		EndIf
		aAdd(aRecs, aGrp[nI][1])
		aAdd(aSldIni, aGrp[nI][14])
	Next nI

	// Créditos: emissão mais antiga, vencimento real, identificação completa (DF04)
	aSort(aCred, , , {|x, y| DToS(x[10]) + DToS(x[12]) + x[3] + x[4] + x[5] + PadR(x[6], 3) < ;
	                         DToS(y[10]) + DToS(y[12]) + y[3] + y[4] + y[5] + PadR(y[6], 3)})
	// Débitos: menor valor disponível, vencimento real, emissão, identificação completa
	aSort(aDeb, , , {|x, y| Str(x[19], 18, 2) + DToS(x[12]) + DToS(x[10]) + x[3] + x[4] + x[5] + PadR(x[6], 3) < ;
	                        Str(y[19], 18, 2) + DToS(y[12]) + DToS(y[10]) + y[3] + y[4] + y[5] + PadR(y[6], 3)})

	// Movimentos de compensação que os títulos já têm (para a origem F0121201 e o vínculo do movimento)
	cFilAnt  := ID64CHH(aGrp[1])
	aE5Antes := ID64E5(aRecs)

	// Preparo até aqui (trava, revalidação, valores pela rotina padrão); no laço, o que não é MaIntBxCR também é preparo
	aT[1]  := ID64SEG(nIni0)
	nIniTr := Seconds()

	Begin Transaction
		// Cada débito consome os créditos na ordem; sobra fica no crédito, falta fica nos maiores débitos
		nJ := 1
		For nI := 1 To Len(aDeb)
			While lOk .And. nJ <= Len(aCred)
				// Data: data do servidor, Date() (regra do ID64MIT5) - Chamado 001082 - 18/12/2026
				dDtComp   := ID64CHJ(aCred[nJ][10], aDeb[nI][10], dDtBase, dDataFin, dUlMes)
				dDataBase := dDtComp
				cFilAnt   := ID64CHH(aDeb[nI])
				aTx       := ID64TXM(dDtComp, aGrp)

				// Valores apurados pela rotina padrão na data da compensação (abatimentos, retenções, taxa do dia)
				nDispD := ID64CHB(aDeb[nI][1], dDtComp, aTx)
				If nDispD <= 0
					Exit
				EndIf
				nDispC := ID64CHB(aCred[nJ][1], dDtComp, aTx)
				If nDispC <= 0
					nJ++
					Loop
				EndIf
				nVal  := Round(Min(nDispD, nDispC), 2)
				nSldC := ID64SLD(aCred[nJ][1])
				nSldD := ID64SLD(aDeb[nI][1])
				aAdd(aPlano, {aCred[nJ][1], aDeb[nI][1], nVal, nJ, nI})
				aAdd(aMovE5, {ID64E5({aCred[nJ][1]}), ID64E5({aDeb[nI][1]})})

				lMsErroAuto := .F.
				nIni        := Seconds()
				lMaInt      := MaIntBxCR(3, {aDeb[nI][1]}, , {aCred[nJ][1]}, , {.F., .F., .F., .F., .F., .F.}, , , , , nVal, , {nVal}, , 0, aTx)
				aT[2]       += ID64SEG(nIni)
				aT[5]++
				If !lMaInt
					cMotivo := "a compensação padrão (MaIntBxCR) recusou a operação " + cValToChar(Len(aPlano)) + " (" + ID64CHN(aCred[nJ]) + " x " + ;
					           ID64CHN(aDeb[nI]) + ")" + Iif(lMsErroAuto, ": " + ID64LOG(), "")
					lOk     := .F.
				ElseIf lMsErroAuto
					cMotivo := "a compensação padrão (MaIntBxCR) registrou erro na operação " + cValToChar(Len(aPlano)) + " (" + ID64CHN(aCred[nJ]) + ;
					           " x " + ID64CHN(aDeb[nI]) + "): " + ID64LOG()
					lOk     := .F.
				Else
					nNovoC := ID64SLD(aCred[nJ][1])
					nNovoD := ID64SLD(aDeb[nI][1])
					If nNovoC < 0 .Or. nNovoD < 0 .Or. nNovoC >= nSldC .Or. nNovoD >= nSldD
						cMotivo := "saldo não baixado como esperado depois da operação " + cValToChar(Len(aPlano)) + " (crédito " + cValToChar(nSldC) + ;
						           "->" + cValToChar(nNovoC) + ", débito " + cValToChar(nSldD) + "->" + cValToChar(nNovoD) + ")"
						lOk     := .F.
					ElseIf Type("_nChvFal") == "N" .And. _nChvFal == Len(aPlano)
						// Gancho só da bancada de teste (a Private não existe na execução normal): força falha no meio do grupo
						cMotivo := "falha simulada na operação " + cValToChar(Len(aPlano)) + " (teste de reversão)"
						lOk     := .F.
					EndIf
				EndIf

				If !lOk
					DisarmTransaction()
					Exit
				EndIf

				// Vínculo do movimento: registros CMP novos do crédito e do débito nesta operação
				aMovE5[Len(aMovE5)] := {ID64CHW(ID64E5({aCred[nJ][1]}), aMovE5[Len(aMovE5)][1]), ID64CHW(ID64E5({aDeb[nI][1]}), aMovE5[Len(aMovE5)][2])}

				// O débito foi atendido (o menor valor era o dele): segue para o próximo débito; senão o crédito acabou
				If nVal >= nDispD
					Exit
				EndIf
				nJ++
			EndDo
			If !lOk
				Exit
			EndIf
		Next nI
		aT[1] += Max(ID64SEG(nIniTr) - aT[2], 0)

		If lOk
			// Saldos gravados na transação: é o que tem de estar no banco depois do commit
			For nI := 1 To Len(aRecs)
				aAdd(aSldFim, ID64SLD(aRecs[nI]))
			Next nI
			// Pelo schedule o padrão grava a origem "RPC": grava F0121201, como no ID64MIT5 (chamado 001028)
			cFilAnt := ID64CHH(aGrp[1])
			If IsBlind()
				ID64ORI(aRecs, aE5Antes)
			EndIf
			// Histórico técnico na mesma transação: movimento e registro entram juntos ou não entram
			For nI := 1 To Len(aPlano)
				ID64CHR(cChave, cLote, aPlano[nI], aCred[aPlano[nI][4]], aDeb[aPlano[nI][5]], aMovE5[nI])
			Next nI
		EndIf
	End Transaction

	cFilAnt   := cFilBkp
	dDataBase := dDtBase
	ID64CHU(aLock)

	aDeal     := aClone(_aChvDeal)
	_aChvDeal := {}

	// Conferência depois do commit, lendo o banco (não o buffer)
	For nI := 1 To Len(aRecs)
		nLido := ID64SLD(aRecs[nI])
		cDiag += Iif(Empty(cDiag), "", ", ") + cValToChar(aRecs[nI]) + ":" + cValToChar(aSldIni[nI]) + "->" + cValToChar(nLido)
		If !lOk .Or. nLido <> aSldFim[nI]
			lPlano := .F.
		EndIf
		If nLido <> aSldIni[nI]
			lInicio := .F.
		EndIf
	Next nI

	If lOk .And. lPlano
		// Sucesso: integral ou parcial, oculto no monitor; DealerNet só agora, depois do commit conferido
		nIni := Seconds()
		For nI := 1 To Len(aDeal)
			U_fLiqDeal(aDeal[nI][1], aDeal[nI][2], aDeal[nI][3], aDeal[nI][4])
		Next nI
		aT[4] := ID64SEG(nIni)
		ID64CHF("", cChave, "compensação por chave concluída na tentativa " + cLote)
		cRet := "OK"
	ElseIf lInicio
		// Reversão confirmada: erro no monitor; os títulos seguem para a lógica por Atribuição nesta rodada
		If lOk
			cMotivo := "compensação desfeita ao encerrar a transação"
		EndIf
		ID64CHO(cChave, cLote, "E", "2", "Erro - compensação por chave revertida por inteiro (" + cMotivo + "); saldos conferidos iguais ao início [" + cDiag + "]", aGrp)
		cRet := "ERRO"
	Else
		// Integridade não confirmada: bloqueia a chave e os títulos até a regularização
		ID64CHO(cChave, cLote, "I", "2", "Erro - integridade não confirmada na compensação por chave (" + Iif(Empty(cMotivo), "saldos diferentes do gravado", cMotivo) + ;
		        "); títulos bloqueados até a regularização [" + cDiag + "]", aGrp)
		For nI := 1 To Len(aRecs)
			aAdd(_aChvBlq, aRecs[nI])
		Next nI
		cRet := "ERRO"
	EndIf

	// Gravação/conferência: o restante do grupo (histórico, origem, commit, conferência do banco, ocorrência)
	aT[3] := Max(ID64SEG(nIni0) - aT[1] - aT[2] - aT[4], 0)

Return {cRet, Iif(cRet == "OK", Len(aPlano), 0), aT}

/*/{Protheus.doc} ID64CHW
Primeiro RecNo da SE5 que está em aDepois e não estava em aAntes
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@param aDepois, Array, RecNos da SE5 depois
@param aAntes, Array, RecNos da SE5 antes
@return Numeric, RecNo novo (0 = nenhum)
/*/
Static Function ID64CHW(aDepois, aAntes)
	Local nI := 0

	For nI := 1 To Len(aDepois)
		If aScan(aAntes, aDepois[nI]) == 0
			Return aDepois[nI]
		EndIf
	Next nI

Return 0

/*/{Protheus.doc} ID64CHU
Libera as travas dos títulos da SE1
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@param aLock, Array, RecNos travados
@return Nil
/*/
Static Function ID64CHU(aLock)
	Local nI := 0

	For nI := 1 To Len(aLock)
		SE1->(DbRUnlock(aLock[nI]))
	Next nI

Return Nil

/*/{Protheus.doc} ID64CHR
Grava a linha de histórico (evento M, situação 1, oculta no monitor) de um movimento de compensação por chave
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@param cChave, Character, chave
@param cLote, Character, tentativa
@param aOp, Array, operação do plano {rec crédito, rec débito, valor}
@param aCr, Array, crédito
@param aDb, Array, débito
@param aE5, Array, {RecNo SE5 do crédito, RecNo SE5 do débito}
@return Nil
/*/
Static Function ID64CHR(cChave, cLote, aOp, aCr, aDb, aE5)

	DbSelectArea("Z13")
	RecLock("Z13", .T.)
	ID64CHZ(aCr, aDb)
	Z13->Z13_ID     := GetSXENum("Z13", "Z13_ID")
	Z13->Z13_STATUS := "1"
	Z13->Z13_MODAL  := "C"
	Z13->Z13_CHAVE  := cChave
	Z13->Z13_LOTE   := cLote
	Z13->Z13_EVENTO := "M"
	Z13->Z13_VLCMP  := aOp[3]
	Z13->Z13_E5CR   := aE5[1]
	Z13->Z13_E5DB   := aE5[2]
	Z13->Z13_LOG    := "Compensado por chave " + AllTrim(cChave) + ": " + ID64CHN(aCr) + " x " + ID64CHN(aDb) + " valor " + ;
	                   AllTrim(Transform(aOp[3], "@E 999,999,999,999.99")) + " (tentativa " + cLote + ") - " + DToC(Date()) + " " + Time()
	Z13->(MsUnlock())
	ConfirmSX8()

Return Nil

/*/{Protheus.doc} ID64CHZ
Preenche na Z13 posicionada (em RecLock) os dados do crédito (Z13_1*) e do débito (Z13_2*)
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@param aCr, Array, crédito (pode ser vazio)
@param aDb, Array, débito (pode ser vazio)
@return Nil
/*/
Static Function ID64CHZ(aCr, aDb)

	Z13->Z13_TPFIN := "1"
	Z13->Z13_DTHR  := SubStr(DToC(Date(), "dd/mm/yy") + " às " + Time(), 1, 19)
	If Len(aCr) > 0
		Z13->Z13_FILIAL := aCr[2]
		Z13->Z13_1PREFI := aCr[3]
		Z13->Z13_1NUM   := aCr[4]
		Z13->Z13_1PARCE := aCr[5]
		Z13->Z13_1TIPO  := aCr[6]
		Z13->Z13_1CLIEN := aCr[7]
		Z13->Z13_1LOJA  := aCr[8]
		Z13->Z13_1DESCC := aCr[9]
		Z13->Z13_1EMIS  := aCr[10]
		Z13->Z13_1VENC  := aCr[11]
		Z13->Z13_1VENCR := aCr[12]
		Z13->Z13_1VALOR := aCr[13]
		Z13->Z13_1SALDO := aCr[14]
		Z13->Z13_REC1   := aCr[1]
	EndIf
	If Len(aDb) > 0
		If Len(aCr) == 0
			Z13->Z13_FILIAL := aDb[2]
		EndIf
		Z13->Z13_2PREFI := aDb[3]
		Z13->Z13_2NUM   := aDb[4]
		Z13->Z13_2PARCE := aDb[5]
		Z13->Z13_2TIPO  := aDb[6]
		Z13->Z13_2FORNE := aDb[7]
		Z13->Z13_2LOJA  := aDb[8]
		Z13->Z13_2DESCF := aDb[9]
		Z13->Z13_2EMISS := aDb[10]
		Z13->Z13_2VENC  := aDb[11]
		Z13->Z13_2VENCR := aDb[12]
		Z13->Z13_2VALOR := aDb[13]
		Z13->Z13_2SALDO := aDb[14]
		Z13->Z13_REC2   := aDb[1]
	EndIf

Return Nil

/*/{Protheus.doc} ID64CHO
Registra (ou atualiza) a ocorrência aberta da chave no monitor: uma linha por chave, sem duplicar a cada rodada.
Evento D (divergência), E (erro com reversão confirmada), I (integridade não confirmada) e A (aguardando).
O texto começa por "Divergência", "Erro" ou "Aguardando", a mesma classificação do monitor
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@param cChave, Character, chave
@param cLote, Character, tentativa
@param cEvento, Character, evento
@param cStatus, Character, situação da Z13 (2 erro, 3 aguardando)
@param cLog, Character, texto
@param aGrp, Array, títulos do grupo (o primeiro crédito e o primeiro débito identificam a linha no monitor)
@return Nil
/*/
Static Function ID64CHO(cChave, cLote, cEvento, cStatus, cLog, aGrp)
	Local aCr    := {}
	Local aDb    := {}
	Local nI     := 0
	Local nRec   := 0
	Local cAlias := ""

	For nI := 1 To Len(aGrp)
		If Empty(aCr) .And. ID64CRD(aGrp[nI][6])
			aCr := aGrp[nI]
		ElseIf Empty(aDb) .And. !ID64CRD(aGrp[nI][6])
			aDb := aGrp[nI]
		EndIf
	Next nI

	cLog := Left(cLog + " | Chave " + AllTrim(cChave) + " | " + cValToChar(Len(aGrp)) + " título(s) - " + DToC(Date()) + " " + Time(), 4000)

	// Ocorrência aberta da mesma chave (D, E ou A); a de integridade (I) nunca é reaproveitada
	cAlias := MPSysOpenQuery("SELECT R_E_C_N_O_ REC FROM " + RetSqlName("Z13") + " WHERE D_E_L_E_T_ = ' ' AND Z13_MODAL = 'C' " + ;
	                         "AND Z13_CHAVE = '" + StrTran(cChave, "'", "''") + "' AND Z13_STATUS IN ('2', '3') AND Z13_EVENTO IN ('D', 'E', 'A') ORDER BY R_E_C_N_O_")
	If (cAlias)->(!Eof())
		nRec := (cAlias)->REC
	EndIf
	(cAlias)->(DbCloseArea())

	DbSelectArea("Z13")
	If nRec > 0 .And. cEvento <> "I"
		Z13->(DbGoto(nRec))
		RecLock("Z13", .F.)
	Else
		RecLock("Z13", .T.)
		Z13->Z13_ID := GetSXENum("Z13", "Z13_ID")
		ConfirmSX8()
	EndIf
	ID64CHZ(aCr, aDb)
	Z13->Z13_STATUS := cStatus
	Z13->Z13_MODAL  := "C"
	Z13->Z13_CHAVE  := cChave
	Z13->Z13_LOTE   := cLote
	Z13->Z13_EVENTO := cEvento
	Z13->Z13_LOG    := cLog
	Z13->(MsUnlock())

Return Nil

/*/{Protheus.doc} ID64CHF
Encerra (situação 1, oculta) as ocorrências abertas D/E/A da compensação por chave: as de uma chave (cChave
informada) ou, no fim da rodada, as que não foram avaliadas na rodada (chave limpa, títulos liquidados ou grupo
que ficou só com créditos ou só com débitos). A de integridade (I) só sai pela regularização
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@param cRodada, Character, identificador da rodada (AAAAMMDDHHMMSS) - usado quando cChave vem vazia
@param cChave, Character, chave (opcional)
@param cMotivo, Character, motivo do encerramento (opcional)
@return Nil
/*/
Static Function ID64CHF(cRodada, cChave, cMotivo)
	Local cAlias := ""
	Local cQuery := ""

	Default cChave  := ""
	Default cMotivo := "grupo sem crédito e débito com saldo na chave ou chave removida"

	cQuery := "SELECT R_E_C_N_O_ REC, Z13_LOTE FROM " + RetSqlName("Z13") + " WHERE D_E_L_E_T_ = ' ' AND Z13_MODAL = 'C' "
	cQuery += "AND Z13_STATUS IN ('2', '3') AND Z13_EVENTO IN ('D', 'E', 'A') "
	If !Empty(cChave)
		cQuery += "AND Z13_CHAVE = '" + StrTran(cChave, "'", "''") + "' "
	EndIf
	cAlias := MPSysOpenQuery(cQuery)

	DbSelectArea("Z13")
	While (cAlias)->(!Eof())
		If !Empty(cChave) .Or. Left((cAlias)->Z13_LOTE, 14) <> cRodada
			Z13->(DbGoto((cAlias)->REC))
			If Z13->(!Eof()) .And. RecLock("Z13", .F.)
				Z13->Z13_STATUS := "1"
				Z13->Z13_LOG    := Left(AllTrim(Z13->Z13_LOG) + " | Encerrada em " + DToC(Date()) + " " + Time() + ": " + cMotivo, 4000)
				Z13->(MsUnlock())
			EndIf
		EndIf
		(cAlias)->(DbSkip())
	EndDo
	(cAlias)->(DbCloseArea())

Return Nil

/*/{Protheus.doc} ID64CHI
Chaves com ocorrência de integridade não confirmada em aberto (evento I, situação 2): ficam paradas até a regularização
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@return Array, chaves bloqueadas (sem espaços à direita)
@history 12/12/2026, Joni, Chamado 001053 - desempenho: uma consulta só por execução (antes era uma por chave)
/*/
Static Function ID64CHI()
	Local aRet   := {}
	Local cAlias := MPSysOpenQuery("SELECT DISTINCT Z13_CHAVE CHAVE FROM " + RetSqlName("Z13") + " WHERE D_E_L_E_T_ = ' ' AND Z13_MODAL = 'C' " + ;
	                               "AND Z13_STATUS = '2' AND Z13_EVENTO = 'I'")

	While (cAlias)->(!Eof())
		aAdd(aRet, AllTrim((cAlias)->CHAVE))
		(cAlias)->(DbSkip())
	EndDo
	(cAlias)->(DbCloseArea())

Return aRet

/*/{Protheus.doc} ID64CHQ
Inclui na lista de bloqueio (_aChvBlq) os títulos que estão com a chave bloqueada por integridade, para que a lógica
por Atribuição também não os processe até a regularização (MIT031 item 9)
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@param cChave, Character, chave
@return Nil
/*/
Static Function ID64CHQ(cChave)
	Local cAlias := MPSysOpenQuery("SELECT R_E_C_N_O_ REC FROM " + RetSqlName("SE1") + " WHERE D_E_L_E_T_ = ' ' AND E1_XCHVCMP = '" + StrTran(cChave, "'", "''") + "'")

	While (cAlias)->(!Eof())
		aAdd(_aChvBlq, (cAlias)->REC)
		(cAlias)->(DbSkip())
	EndDo
	(cAlias)->(DbCloseArea())

Return Nil

/*/{Protheus.doc} ID64CHE
Conciliação dos estornos (VT06). Para cada movimento de compensação por chave (evento M) cujo registro da SE5 foi
estornado (registro "ES" do mesmo título e sequência, ou o próprio movimento excluído), limpa a chave dos dois
títulos daquele movimento - só se a chave atual ainda for a da compensação estornada - e marca o histórico como
estornado (evento R). Não depende do caminho do estorno (FINA330 ou outra rotina) e roda antes de montar os grupos,
para o par estornado não ser compensado de novo pela mesma chave
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@return Numeric, quantidade de movimentos conciliados
/*/
Static Function ID64CHE()
	Local nQtd   := 0
	Local cAlias := ""
	Local cQuery := ""
	Local cSE5   := RetSqlName("SE5")
	Local cLimpo := ""

	cQuery := "SELECT Z13.R_E_C_N_O_ RECZ13, Z13.Z13_CHAVE, Z13.Z13_REC1, Z13.Z13_REC2 "
	cQuery += "FROM " + RetSqlName("Z13") + " Z13 "
	cQuery += "JOIN " + cSE5 + " E5 ON E5.R_E_C_N_O_ = Z13.Z13_E5DB "
	cQuery += "WHERE Z13.D_E_L_E_T_ = ' ' AND Z13.Z13_MODAL = 'C' AND Z13.Z13_EVENTO = 'M' AND Z13.Z13_E5DB > 0 "
	cQuery += "AND (E5.D_E_L_E_T_ = '*' OR EXISTS (SELECT 1 FROM " + cSE5 + " ES WHERE ES.D_E_L_E_T_ = ' ' "
	cQuery += "AND ES.E5_TIPODOC = 'ES' AND ES.E5_FILIAL = E5.E5_FILIAL AND ES.E5_PREFIXO = E5.E5_PREFIXO "
	cQuery += "AND ES.E5_NUMERO = E5.E5_NUMERO AND ES.E5_PARCELA = E5.E5_PARCELA AND ES.E5_TIPO = E5.E5_TIPO "
	cQuery += "AND ES.E5_CLIFOR = E5.E5_CLIFOR AND ES.E5_LOJA = E5.E5_LOJA AND ES.E5_SEQ = E5.E5_SEQ)) "
	cQuery += "ORDER BY Z13.R_E_C_N_O_"
	cAlias := MPSysOpenQuery(cQuery)

	DbSelectArea("Z13")
	While (cAlias)->(!Eof())
		cLimpo := ""
		If ID64CHC((cAlias)->Z13_REC1, (cAlias)->Z13_CHAVE)
			cLimpo += "crédito"
		EndIf
		If ID64CHC((cAlias)->Z13_REC2, (cAlias)->Z13_CHAVE)
			cLimpo += Iif(Empty(cLimpo), "", " e ") + "débito"
		EndIf

		Z13->(DbGoto((cAlias)->RECZ13))
		If Z13->(!Eof()) .And. RecLock("Z13", .F.)
			Z13->Z13_EVENTO := "R"
			Z13->Z13_LOG    := Left(AllTrim(Z13->Z13_LOG) + " | Estorno identificado em " + DToC(Date()) + " " + Time() + ;
			                   Iif(Empty(cLimpo), ": chave já alterada nos títulos, mantida", ": chave limpa no " + cLimpo), 4000)
			Z13->(MsUnlock())
			nQtd++
		EndIf
		(cAlias)->(DbSkip())
	EndDo
	(cAlias)->(DbCloseArea())

Return nQtd

/*/{Protheus.doc} ID64CHC
Limpa a chave do título se ela ainda for a da compensação estornada, registrando a auditoria
@type static function
@author Joni
@since 09/12/2026
@version 12.1.2510
@param nRec, Numeric, RecNo da SE1
@param cChave, Character, chave da compensação estornada
@return Logical, .T. quando limpou
/*/
Static Function ID64CHC(nRec, cChave)
	Local lRet := .F.

	SE1->(DbGoto(nRec))
	If SE1->(!Eof()) .And. !SE1->(Deleted()) .And. SE1->E1_XCHVCMP == cChave
		lRet := U_ID64CHA(nRec, "", .T., "ESTORNO")[1]
	EndIf

Return lRet

/*/{Protheus.doc} ID64CHA
Grava ou limpa a Chave de Compensação de um título, só no campo E1_XCHVCMP (sem FINA040 e sem os tratamentos
bancários da Alteração em Massa), com revalidação no momento da gravação e auditoria na Z13 (evento K, oculta no
monitor): título, usuário, data/hora, operação, chave anterior e nova. Usada pela Alteração em Massa (EVSCAMPO) e
pela limpeza no estorno. Normaliza: maiúsculas, sem espaços externos
@type user function
@author Joni
@since 09/12/2026
@version 12.1.2510
@param nRec, Numeric, RecNo do título na SE1
@param cNova, Character, chave nova (ignorada quando lLimpa)
@param lLimpa, Logical, .T. limpa a chave
@param cOrigem, Character, quem chamou (EVSCAMPO, ESTORNO)
@return Array, {gravou, mensagem}
@history 09/12/2026, Joni, Chamado 001053 - GAP 212 v2, compensação por Chave de Compensação (MIT031 v1.0)
/*/
User Function ID64CHA(nRec, cNova, lLimpa, cOrigem)
	Local aArea  := GetArea()
	Local aAreaE := {}
	Local cAnt   := ""
	Local cTit   := ""
	Local nTam   := 0
	Local aTit   := {}
	Local aRet   := {.F., ""}

	Default cNova   := ""
	Default lLimpa  := .F.
	Default cOrigem := ""

	If !ID64CHD()
		RestArea(aArea)
		Return {.F., "dicionário da Chave de Compensação não aplicado"}
	EndIf

	aAreaE := SE1->(GetArea())
	nTam   := TamSX3("E1_XCHVCMP")[1]
	cNova  := Upper(AllTrim(cNova))

	SE1->(DbGoto(nRec))
	If SE1->(Eof()) .Or. SE1->(Deleted())
		aRet := {.F., "título não localizado (RecNo " + cValToChar(nRec) + ")"}
	Else
		cTit := AllTrim(SE1->E1_TIPO) + " " + AllTrim(SE1->E1_PREFIXO) + "/" + AllTrim(SE1->E1_NUM) + ;
		        Iif(Empty(SE1->E1_PARCELA), "", "-" + AllTrim(SE1->E1_PARCELA))
		cAnt := SE1->E1_XCHVCMP

		Do Case
			Case !lLimpa .And. Len(cNova) > nTam
				aRet := {.F., cTit + ": chave com mais de " + cValToChar(nTam) + " caracteres"}
			// Revalidação na gravação: a seleção da tela pode estar desatualizada (MIT031 item 14)
			Case !lLimpa .And. SE1->E1_SALDO <= 0
				aRet := {.F., cTit + ": sem saldo"}
			Case !lLimpa .And. !Empty(SE1->E1_NUMBOR)
				aRet := {.F., cTit + ": no borderô " + AllTrim(SE1->E1_NUMBOR)}
			Case !lLimpa .And. !Empty(SE1->E1_XSTAPRO) .And. SE1->E1_XSTAPRO <> "A"
				aRet := {.F., cTit + ": em workflow de aprovação (situação " + SE1->E1_XSTAPRO + ")"}
			Case PadR(Iif(lLimpa, "", cNova), nTam) == cAnt
				aRet := {.F., cTit + ": chave já era " + Iif(Empty(cAnt), "vazia", AllTrim(cAnt))}
			Case !SE1->(SimpleLock())
				aRet := {.F., cTit + ": título em uso por outro usuário ou rotina"}
			OtherWise
				SE1->E1_XCHVCMP := Iif(lLimpa, Space(nTam), cNova)
				SE1->(MsUnlock())

				// Auditoria: Z13 evento K, situação 1 (não aparece no monitor)
				aTit := {SE1->(Recno()), SE1->E1_FILIAL, SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, AllTrim(SE1->E1_TIPO), SE1->E1_CLIENTE, ;
				         SE1->E1_LOJA, SE1->E1_NOMCLI, SE1->E1_EMISSAO, SE1->E1_VENCTO, SE1->E1_VENCREA, SE1->E1_VALOR, SE1->E1_SALDO}
				DbSelectArea("Z13")
				RecLock("Z13", .T.)
				If ID64CRD(aTit[6])
					ID64CHZ(aTit, {})
				Else
					ID64CHZ({}, aTit)
				EndIf
				Z13->Z13_ID     := GetSXENum("Z13", "Z13_ID")
				Z13->Z13_STATUS := "1"
				Z13->Z13_MODAL  := "C"
				Z13->Z13_CHAVE  := Iif(lLimpa, cAnt, cNova)
				Z13->Z13_EVENTO := "K"
				Z13->Z13_LOG    := "Chave de Compensação " + Iif(lLimpa, "limpa", Iif(Empty(cAnt), "incluída", "substituída")) + " - " + cTit + ;
				                   " - de '" + AllTrim(cAnt) + "' para '" + Iif(lLimpa, "", cNova) + "' - usuário " + ;
				                   Iif(Empty(__cUserId), "(rotina automática)", AllTrim(__cUserId) + " " + AllTrim(UsrRetName(__cUserId))) + " - origem " + cOrigem + " - " + DToC(Date()) + " " + Time()
				Z13->(MsUnlock())
				ConfirmSX8()
				aRet := {.T., cTit + ": chave " + Iif(lLimpa, "limpa", "gravada")}
		EndCase
	EndIf

	RestArea(aAreaE)
	RestArea(aArea)
Return aRet
