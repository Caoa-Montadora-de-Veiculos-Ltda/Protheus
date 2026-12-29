#INCLUDE "PROTHEUS.CH"

#DEFINE HLP_ROT    "F0192701"
#DEFINE PAR_MOTCP  "FS_C019271"
#DEFINE PAR_MOTCR  "FS_C019272"
#DEFINE MOT_DACAO  "DAC"
#DEFINE MOV_BCO_N  "N"
#DEFINE PFX_VINCP  "CP"
#DEFINE PFX_SALDO  "SALDO CP"

/*/{Protheus.doc} F0192701
Geração de título a pagar a partir do título a receber posicionado (Gera CP),
com baixa do valor enviado ao contas a pagar pelo motivo do parâmetro
FS_C019271 e, opcionalmente, baixa do saldo remanescente pelo motivo de baixa
informado pelo usuário. Inclusão e baixas são executadas em uma única transação
(F0192706).
@type user function
@author Saulo Colpa
@since 03/11/2026
@version 12.1.2510
@return nil, sem retorno
@obs Chamada pelo item de menu Gera CP do Contas a Receber (U_xGerCP, FI040ROT_PE.prw), com SE1 posicionado.
@obs Fluxo: F0192702 (consistência) > F0192713 (motivo FS_C019271) > F0192703 (tela) > F0192706 (processamento).
@see F0192706
/*/
User Function F0192701()
	Local aArea      := FWGetArea()
	Local aAreaSE1   := SE1->( FWGetArea() )
	Local aDados     := {}
	Local cMotCP     := ""

	If F0192702()
		cMotCP := F0192713( PAR_MOTCP )

		If !Empty( cMotCP )
			aDados := F0192703()

			If Len( aDados ) > 0
				F0192706( aDados, cMotCP )
			EndIf
		EndIf
	EndIf

	FWRestArea( aAreaSE1 )
	FWRestArea( aArea )

Return Nil

/*/{Protheus.doc} F0192702
Consiste o título a receber posicionado antes de abrir a tela da Gera CP:
forma (E1_XFORMA) contida no parâmetro ES_TIPOSCR, título fora de alçada de
aprovação (E1_XSTAPRO diferente de "P") e saldo (E1_SALDO) maior que zero.
@type static function
@author Saulo Colpa
@since 03/11/2026
@version 12.1.2510
@return logical, .T. se o título pode ser utilizado; .F. após exibir a mensagem do impedimento
@obs A forma é testada com o operador $ (contém) sobre ES_TIPOSCR, padrão "ACS;DPC;".
/*/
Static Function F0192702()
	Local lRet      := .T.
	Local cTiposCR  := GetMV( "ES_TIPOSCR", .F., "ACS;DPC;" )

	If !( SE1->E1_XFORMA $ cTiposCR )
		F0192709( "Título com forma (" + AllTrim( SE1->E1_XFORMA ) + ") não permitida para esta rotina.", ;
		          "Formas permitidas: " + cTiposCR )
		lRet := .F.

	ElseIf SE1->E1_XSTAPRO == "P"
		F0192709( "Título em alçada de aprovação.", ;
		          "Aguarde a aprovação do título para gerar o contas a pagar." )
		lRet := .F.

	ElseIf SE1->E1_SALDO <= 0
		F0192709( "Título sem saldo em aberto.", ;
		          "Selecione um título a receber com saldo." )
		lRet := .F.
	EndIf

Return lRet

/*/{Protheus.doc} F0192703
Tela de geração do contas a pagar: fornecedor, loja, natureza (padrão ES_NATCP),
valor a enviar, vencimento, histórico, opção Baixa saldo e motivo de baixa
(consulta F7G, habilitado somente com Baixa saldo marcada).
@type static function
@author Saulo Colpa
@since 03/11/2026
@version 12.1.2510
@return array, vazio se cancelado; senão {cFornecedor, cLoja, cNatureza, nValor, dVencimento, cHist, lBaixaSld, cMotBx}
@obs A confirmação é validada por F0192712.
/*/
Static Function F0192703()
	Local aRet        := {}
	Local oDlg
	Local oGetMot
	Local oGetDes
	Local nTamMot     := GetSX3Cache( "F7G_SIGLA" , "X3_TAMANHO" )
	Local nTamDes     := GetSX3Cache( "F7G_DESCRI", "X3_TAMANHO" )
	Local cPictVal    := PesqPict( "SE2", "E2_VALOR" )
	Local cFornecedor := Space( TamSX3( "E2_FORNECE" )[1] )
	Local cLoja       := Space( TamSX3( "E2_LOJA" )[1] )
	Local cNatureza   := PadR( GetMV( "ES_NATCP", .F., "" ), TamSX3( "E2_NATUREZ" )[1] )
	Local nSalTit     := SE1->E1_SALDO
	Local nValor      := 0
	Local dVencimento := CToD( "" )
	Local cHist       := Space( TamSX3( "E2_HIST" )[1] )
	Local lBaixaSld   := .F.
	Local cMotBx      := Space( nTamMot )
	Local lCont       := .F.

	DEFINE DIALOG oDlg TITLE "Geração Contas a Pagar" FROM 0, 0 TO 360, 420 PIXEL

	TSay():New( 010, 010, {|| "Fornecedor" }, oDlg,,,,,, .T.,,, 200, 10 )
	TGet():New( 008, 060, {|u| If( PCount() > 0, cFornecedor := u, cFornecedor ) }, oDlg, 050, 010, "@!",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F., "SA2", "cFornecedor" )

	TSay():New( 025, 010, {|| "Loja" }, oDlg,,,,,, .T.,,, 200, 10 )
	TGet():New( 023, 060, {|u| If( PCount() > 0, cLoja := u, cLoja ) }, oDlg, 020, 010, "@!",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.,, "cLoja" )

	TSay():New( 040, 010, {|| "Natureza" }, oDlg,,,,,, .T.,,, 200, 10 )
	TGet():New( 038, 060, {|u| If( PCount() > 0, cNatureza := u, cNatureza ) }, oDlg, 050, 010, "@!",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F., "SED", "cNatureza" )

	TSay():New( 055, 010, {|| "Valor Título" }, oDlg,,,,,, .T.,,, 200, 10 )
	TGet():New( 053, 060, {|| nSalTit }, oDlg, 050, 010, cPictVal,, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .T., .F.,, "nSalTit" )

	TSay():New( 070, 010, {|| "Valor" }, oDlg,,,,,, .T.,,, 200, 10 )
	TGet():New( 068, 060, {|u| If( PCount() > 0, nValor := u, nValor ) }, oDlg, 050, 010, cPictVal, {|| F0192704( nValor, nSalTit ) }, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.,, "nValor" )

	TSay():New( 070, 120, {|| "Saldo" }, oDlg,,,,,, .T.,,, 200, 10 )
	TGet():New( 068, 140, {|| nSalTit - nValor }, oDlg, 050, 010, cPictVal,, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .T., .F.,, "nSalTit - nValor" )

	TSay():New( 085, 010, {|| "Vencimento" }, oDlg,,,,,, .T.,,, 200, 10 )
	TGet():New( 083, 060, {|u| If( PCount() > 0, dVencimento := u, dVencimento ) }, oDlg, 050, 010, "",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.,, "dVencimento" )

	TSay():New( 100, 010, {|| "Histórico" }, oDlg,,,,,, .T.,,, 200, 10 )
	TGet():New( 098, 060, {|u| If( PCount() > 0, cHist := u, cHist ) }, oDlg, 140, 010, "@!",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.,, "cHist" )

	TSay():New( 115, 010, {|| "Motivo Bx." }, oDlg,,,,,, .T.,,, 200, 10 )
	oGetMot := TGet():New( 113, 060, {|u| If( PCount() > 0, cMotBx := u, cMotBx ) }, oDlg, 030, 010, "@!", {|| F0192705( cMotBx, oGetDes ) }, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F., "F7G", "cMotBx" )
	oGetDes := TGet():New( 113, 095, {|| F0192711( cMotBx, nTamDes ) }, oDlg, 105, 010, "",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .T., .F.,, "cDesMot" )
	oGetMot:Disable()

	TCheckBox():New( 130, 010, "Baixa saldo pelo motivo informado", {|u| If( PCount() > 0, lBaixaSld := F0192710( u, oGetMot, oGetDes, nTamMot ), lBaixaSld ) }, oDlg, 150, 010,,,,,,,, .T. )

	TButton():New( 150, 010, "Confirmar", oDlg, {|| If( F0192712( cFornecedor, cLoja, cNatureza, nValor, nSalTit, dVencimento, lBaixaSld, cMotBx ), Eval( {|| lCont := .T., oDlg:End() } ), Nil ) }, 040, 010,,, .F., .T., .F.,, .F.,,, .F. )
	TButton():New( 150, 060, "Cancelar" , oDlg, {|| oDlg:End() }, 040, 010,,, .F., .T., .F.,, .F.,,, .F. )

	ACTIVATE DIALOG oDlg CENTERED

	If lCont
		aRet := { cFornecedor, cLoja, cNatureza, nValor, dVencimento, cHist, lBaixaSld, cMotBx }
	EndIf

Return aRet

/*/{Protheus.doc} F0192704
Validação do valor a enviar: não pode ser negativo nem maior que o saldo do
título de origem.
@type static function
@author Saulo Colpa
@since 03/11/2026
@version 12.1.2510
@param nValor, numeric, valor digitado
@param nSalTit, numeric, saldo do título de origem (E1_SALDO na Gera CP; E2_SALDO na Gera CR)
@return logical, .T. se o valor é válido
@obs Compartilhada pelas telas da Gera CP (F0192703) e da Gera CR (F0192716). Zero é aceito aqui; a obrigatoriedade é consistida na confirmação.
@obs A mensagem formata o saldo com a máscara de E1_SALDO (F0192726) também no contexto da Gera CR.
/*/
Static Function F0192704( nValor, nSalTit )
	Local lRet := .T.

	If nValor < 0
		F0192709( "Valor não pode ser negativo.", "Informe um valor maior ou igual a zero." )
		lRet := .F.

	ElseIf nValor > nSalTit
		F0192709( "Valor maior que o saldo do título.", ;
		          "Informe um valor até " + F0192726( nSalTit ) + "." )
		lRet := .F.
	EndIf

Return lRet

/*/{Protheus.doc} F0192705
Validação do motivo de baixa do saldo: deve existir na F7G e não movimentar
banco (F7G_MOVBCO igual a "N"). Em branco é aceito aqui; a obrigatoriedade
é consistida na confirmação (F0192712).
@type static function
@author Saulo Colpa
@since 03/11/2026
@version 12.1.2510
@param cMotBx, character, sigla do motivo
@param [oGetDes], object, get da descrição para atualização; Nil quando chamada pela confirmação
@return logical, .T. se o motivo é válido ou está em branco
@obs Salva e restaura a área da F7G em volta de F0192725.
/*/
Static Function F0192705( cMotBx, oGetDes )
	Local lRet     := .T.
	Local aAreaF7G := F7G->( FWGetArea() )

	If !Empty( cMotBx )
		If !F0192725( cMotBx )
			F0192709( "Motivo de baixa " + AllTrim( cMotBx ) + " não cadastrado.", ;
			          "Informe um motivo cadastrado em Motivos de Baixa (FINA490)." )
			lRet := .F.

		ElseIf F7G->F7G_MOVBCO <> MOV_BCO_N
			F0192709( "Motivo de baixa " + AllTrim( cMotBx ) + " movimenta banco.", ;
			          "A baixa do saldo aceita somente motivos que não movimentam banco." )
			lRet := .F.
		EndIf
	EndIf

	FWRestArea( aAreaF7G )

	If ValType( oGetDes ) == "O"
		oGetDes:Refresh()
	EndIf

Return lRet

/*/{Protheus.doc} F0192706
Processamento da Gera CP em transação única: inclusão do título a pagar
(F0192707), baixa do valor enviado pelo motivo do parâmetro FS_C019271
(F0192708, histórico "CP" + chave do título a pagar) e, se marcada a opção,
baixa do saldo remanescente (F0192724). Qualquer falha desfaz tudo
(DisarmTransaction).
@type static function
@author Saulo Colpa
@since 03/11/2026
@version 12.1.2510
@param aDados, array, dados confirmados na tela (retorno de F0192703)
@param cMotCP, character, motivo da baixa do valor enviado ao contas a pagar
@return logical, .T. se inclusão e baixas foram gravadas
@obs Declara a Private lMsErroAuto usada pelas rotinas automáticas de F0192707 e F0192708.
@obs O histórico da baixa do valor enviado (F0192727) é a ligação lida pelos pontos de entrada FA070CA4 e FA070CAN no cancelamento da baixa.
/*/
Static Function F0192706( aDados, cMotCP )
	Local lRet        := .F.
	Local cFornecedor := aDados[1]
	Local cLoja       := aDados[2]
	Local cNatureza   := aDados[3]
	Local nValor      := aDados[4]
	Local dVencimento := aDados[5]
	Local cHist       := aDados[6]
	Local lBaixaSld   := aDados[7]
	Local cMotBx      := aDados[8]
	Local nRecSE1     := SE1->( Recno() )
	Local nSaldoRem   := 0
	Local cChaveCP    := ""

	Private lMsErroAuto := .F.

	BEGIN TRANSACTION

		cChaveCP := F0192707( cFornecedor, cLoja, cNatureza, nValor, dVencimento, cHist )
		lRet     := !Empty( cChaveCP )

		If lRet
			SE1->( DbGoTo( nRecSE1 ) )
			lRet := F0192708( cMotCP, nValor, F0192727( cChaveCP, cFornecedor, cLoja ) )
		EndIf

		If lRet .And. lBaixaSld
			lRet := F0192724( nRecSE1, cMotBx, cHist, cChaveCP, @nSaldoRem )
		EndIf

		If !lRet
			DisarmTransaction()
		EndIf

	END TRANSACTION

	SE1->( DbGoTo( nRecSE1 ) )

	If lRet
		MsgInfo( "Processo realizado com sucesso." + CRLF + ;
		         "Título a pagar " + AllTrim( cChaveCP ) + " gerado." + ;
		         If( lBaixaSld .And. nSaldoRem > 0, CRLF + "Saldo de " + F0192726( nSaldoRem ) + " baixado pelo motivo " + AllTrim( cMotBx ) + ".", "" ), ;
		         "Geração Contas a Pagar" )
	Else
		F0192709( "Processo não concluído. Nenhuma gravação foi efetuada.", ;
		          "Verifique o erro apresentado, corrija e execute novamente." )
	EndIf

Return lRet

/*/{Protheus.doc} F0192724
Baixa do saldo remanescente do título a receber e conferência de que o saldo
foi zerado. Executada dentro da transação aberta por F0192706.
@type static function
@author Saulo Colpa
@since 23/11/2026
@version 12.1.2510
@param nRecSE1, numeric, Recno do título a receber (SE1)
@param cMotBx, character, motivo da baixa do saldo (sigla F7G)
@param cHist, character, histórico informado na tela; em branco usa "SALDO CP" + chave do título a pagar
@param cChaveCP, character, chave do título a pagar gerado
@param nSaldoRem, numeric, saldo remanescente apurado (passado por referência)
@return logical, .T. se não havia saldo ou se a baixa zerou o saldo; .F. em erro
/*/
Static Function F0192724( nRecSE1, cMotBx, cHist, cChaveCP, nSaldoRem )
	Local lRet    := .T.
	Local cHistBx := ""

	SE1->( DbGoTo( nRecSE1 ) )
	nSaldoRem := SE1->E1_SALDO

	If nSaldoRem > 0
		cHistBx := If( Empty( cHist ), PFX_SALDO + cChaveCP, cHist )
		lRet    := F0192708( cMotBx, nSaldoRem, cHistBx )

		If lRet
			SE1->( DbGoTo( nRecSE1 ) )
			If SE1->E1_SALDO > 0
				F0192709( "A baixa do saldo foi aceita pela rotina padrão, mas o título permaneceu com saldo de " + ;
				          AllTrim( Transform( SE1->E1_SALDO, PesqPict( "SE1", "E1_SALDO" ) ) ) + ".", ;
				          "Verifique o cadastro do motivo " + AllTrim( cMotBx ) + " e a situação do título. Nenhuma gravação foi efetuada." )
				lRet := .F.
			EndIf
		EndIf
	EndIf

Return lRet

/*/{Protheus.doc} F0192707
Inclusão do título a pagar via FINA050 (rotina automática), com filial,
prefixo e número do título a receber posicionado, tipo igual à forma
(E1_XFORMA) e Tipo Doc. CAOA (E2_XTPSAP) obtido do parâmetro ES_TPCAOA.
Grava em E2_XCR a chave prefixo+número+parcela+tipo do título a receber.
@type static function
@author Saulo Colpa
@since 03/11/2026
@version 12.1.2510
@param cFornecedor, character, código do fornecedor
@param cLoja, character, loja do fornecedor
@param cNatureza, character, natureza do título a pagar
@param nValor, numeric, valor do título a pagar
@param dVencimento, date, vencimento do título a pagar
@param cHist, character, histórico do título a pagar
@return character, chave prefixo+número+parcela+tipo do título gerado; vazio em erro
@obs O conteúdo de ES_TPCAOA é macroexecutado (&) e deve resultar em array de pares {forma, tipo SAP}.
@obs A parcela é definida por U_F0124601 quando compilada; sem ela, usa a parcela do título a receber.
@obs Em sucesso grava o número no parâmetro ES_NUMCP (PutMV). Depende da Private lMsErroAuto de F0192706.
/*/
Static Function F0192707( cFornecedor, cLoja, cNatureza, nValor, dVencimento, cHist )
	Local cRet       := ""
	Local aAreaSE2   := SE2->( FWGetArea() )
	Local cFil       := SE1->E1_FILIAL
	Local cPrefixo   := SE1->E1_PREFIXO
	Local cNumero    := SE1->E1_NUM
	Local cParcela   := SE1->E1_PARCELA
	Local cTipo      := SE1->E1_XFORMA
	Local cChaveCR   := SE1->( E1_PREFIXO + E1_NUM + E1_PARCELA + E1_TIPO )
	Local cTipoSap   := ""
	Local cTpCaoa    := GetNewPar( "ES_TPCAOA", "" )
	Local aTipos     := {}
	Local aParcela   := {}
	Local aVetSE2    := {}
	Local nPos       := 0
	Local lParcOk    := .T.

	If !Empty( cTpCaoa )
		aTipos := &( cTpCaoa )
	EndIf

	If ValType( aTipos ) == "A" .And. Len( aTipos ) > 0
		nPos := aScan( aTipos, {|x| AllTrim( Upper( x[1] ) ) == AllTrim( Upper( cTipo ) ) } )
		If nPos > 0
			cTipoSap := aTipos[nPos][2]
		EndIf
	EndIf

	If Empty( cTipoSap )
		F0192709( "Não foi possível determinar o Tipo Doc. CAOA para a forma " + AllTrim( cTipo ) + ".", ;
		          "Verifique o parâmetro ES_TPCAOA." )
		FWRestArea( aAreaSE2 )
		Return cRet
	EndIf

	If FindFunction( "U_F0124601" )
		aParcela := U_F0124601( cFil, cPrefixo, cNumero, cParcela, cTipo, cFornecedor, cLoja )
		lParcOk  := ValType( aParcela ) == "A" .And. Len( aParcela ) >= 2 .And. aParcela[1]
		If lParcOk
			cParcela := aParcela[2]
		EndIf
	EndIf

	If !lParcOk
		F0192709( "Não foi possível determinar a parcela do título a pagar.", ;
		          "Verifique os títulos já gerados para este fornecedor com o número " + AllTrim( cNumero ) + "." )
		FWRestArea( aAreaSE2 )
		Return cRet
	EndIf

	aAdd( aVetSE2, { "E2_FILIAL" , cFil       , Nil } )
	aAdd( aVetSE2, { "E2_NUM"    , cNumero    , Nil } )
	aAdd( aVetSE2, { "E2_PREFIXO", cPrefixo   , Nil } )
	aAdd( aVetSE2, { "E2_PARCELA", cParcela   , Nil } )
	aAdd( aVetSE2, { "E2_TIPO"   , cTipo      , Nil } )
	aAdd( aVetSE2, { "E2_XTPSAP" , cTipoSap   , Nil } )
	aAdd( aVetSE2, { "E2_NATUREZ", cNatureza  , Nil } )
	aAdd( aVetSE2, { "E2_FORNECE", cFornecedor, Nil } )
	aAdd( aVetSE2, { "E2_LOJA"   , cLoja      , Nil } )
	aAdd( aVetSE2, { "E2_EMISSAO", dDataBase  , Nil } )
	aAdd( aVetSE2, { "E2_VENCTO" , dVencimento, Nil } )
	aAdd( aVetSE2, { "E2_VALOR"  , nValor     , Nil } )
	aAdd( aVetSE2, { "E2_HIST"   , cHist      , Nil } )
	aAdd( aVetSE2, { "E2_XCR"    , cChaveCR   , Nil } )

	lMsErroAuto := .F.
	MSExecAuto( {|x, y| FINA050( x, y ) }, aVetSE2, 3 )

	If lMsErroAuto
		MostraErro()
	Else
		cRet := cPrefixo + cNumero + cParcela + cTipo
		PutMV( "ES_NUMCP", cNumero )
	EndIf

	FWRestArea( aAreaSE2 )

Return cRet

/*/{Protheus.doc} F0192708
Baixa do título a receber posicionado via FINA070 (rotina automática), sem
informar banco, agência ou conta, com juros, multa e desconto zerados.
@type static function
@author Saulo Colpa
@since 03/11/2026
@version 12.1.2510
@param cMotBx, character, motivo da baixa (sigla F7G)
@param nValBx, numeric, valor a baixar
@param cHist, character, histórico da baixa (ajustado ao tamanho de E5_HISTOR)
@return logical, .T. se a baixa foi gravada
@obs A existência de movimento bancário depende do cadastro do motivo (F7G_MOVBCO): o motivo do saldo é consistido por F0192705; o motivo do parâmetro FS_C019271 tem consistida apenas a existência (F0192713).
@obs Depende da Private lMsErroAuto de F0192706.
/*/
Static Function F0192708( cMotBx, nValBx, cHist )
	Local lRet   := .F.
	Local aBaixa := {}

	aAdd( aBaixa, { "E1_PREFIXO" , SE1->E1_PREFIXO, Nil } )
	aAdd( aBaixa, { "E1_NUM"     , SE1->E1_NUM    , Nil } )
	aAdd( aBaixa, { "E1_PARCELA" , SE1->E1_PARCELA, Nil } )
	aAdd( aBaixa, { "E1_TIPO"    , SE1->E1_TIPO   , Nil } )
	aAdd( aBaixa, { "AUTMOTBX"   , cMotBx         , Nil } )
	aAdd( aBaixa, { "AUTDTBAIXA" , dDataBase      , Nil } )
	aAdd( aBaixa, { "AUTHIST"    , PadR( cHist, TamSX3( "E5_HISTOR" )[1] ), Nil } )
	aAdd( aBaixa, { "AUTJUROS"   , 0              , Nil, .T. } )
	aAdd( aBaixa, { "AUTMULTA"   , 0              , Nil, .T. } )
	aAdd( aBaixa, { "AUTDESCONT" , 0              , Nil, .T. } )
	aAdd( aBaixa, { "AUTVALREC"  , nValBx         , Nil } )

	lMsErroAuto := .F.
	MSExecAuto( {|x, y| FINA070( x, y ) }, aBaixa, 3 )

	If lMsErroAuto
		MostraErro()
	Else
		lRet := .T.
	EndIf

Return lRet

/*/{Protheus.doc} F0192709
Apresentação de mensagem de erro padronizada via Help(), com o código de
ajuda F0192701.
@type static function
@author Saulo Colpa
@since 03/11/2026
@version 12.1.2510
@param cMsg, character, problema
@param cSol, character, solução
@return nil, sem retorno
/*/
Static Function F0192709( cMsg, cSol )
	Help( NIL, NIL, HLP_ROT, NIL, cMsg, 1, 0, NIL, NIL, NIL, NIL, .F., { cSol } )
Return Nil

/*/{Protheus.doc} F0192710
Habilita ou desabilita o motivo de baixa conforme a opção "Baixa saldo",
limpando o conteúdo quando desmarcada.
@type static function
@author Saulo Colpa
@since 03/11/2026
@version 12.1.2510
@param lMarcado, logical, novo estado da opção Baixa saldo
@param oGetMot, object, get do motivo de baixa
@param oGetDes, object, get da descrição do motivo
@param nTamMot, numeric, tamanho da sigla do motivo (F7G_SIGLA)
@return logical, estado da opção (o próprio lMarcado)
/*/
Static Function F0192710( lMarcado, oGetMot, oGetDes, nTamMot )

	If lMarcado
		oGetMot:Enable()
	Else
		Eval( oGetMot:bSetGet, Space( nTamMot ) )
		oGetMot:Disable()
	EndIf

	oGetMot:Refresh()
	oGetDes:Refresh()

Return lMarcado

/*/{Protheus.doc} F0192711
Descrição do motivo de baixa para exibição na tela.
@type static function
@author Saulo Colpa
@since 03/11/2026
@version 12.1.2510
@param cMotBx, character, sigla do motivo de baixa
@param nTamDes, numeric, tamanho da descrição (F7G_DESCRI)
@return character, F7G_DESCRI do motivo; espaços se em branco ou não cadastrado
/*/
Static Function F0192711( cMotBx, nTamDes )
	Local cRet     := Space( nTamDes )
	Local aAreaF7G := F7G->( FWGetArea() )

	If !Empty( cMotBx )
		If F0192725( cMotBx )
			cRet := F7G->F7G_DESCRI
		EndIf
	EndIf

	FWRestArea( aAreaF7G )

Return cRet

/*/{Protheus.doc} F0192712
Validação da confirmação da tela da Gera CP: fornecedor/loja e natureza
obrigatórios e existentes, valor maior que zero e dentro do saldo,
vencimento informado e não anterior à data base e, com Baixa saldo marcada,
motivo informado, válido (F0192705) e saldo remanescente maior que zero.
@type static function
@author Saulo Colpa
@since 03/11/2026
@version 12.1.2510
@param cFornecedor, character, código do fornecedor
@param cLoja, character, loja do fornecedor
@param cNatureza, character, natureza do título a pagar
@param nValor, numeric, valor a enviar ao contas a pagar
@param nSalTit, numeric, saldo do título a receber
@param dVencimento, date, vencimento do título a pagar
@param lBaixaSld, logical, indica baixa do saldo remanescente
@param cMotBx, character, motivo da baixa do saldo
@return logical, .T. se a tela pode ser confirmada
/*/
Static Function F0192712( cFornecedor, cLoja, cNatureza, nValor, nSalTit, dVencimento, lBaixaSld, cMotBx )
	Local lRet := .T.

	If Empty( cFornecedor ) .Or. Empty( cLoja )
		F0192709( "Fornecedor e loja são obrigatórios.", "Informe o fornecedor e a loja do título a pagar." )
		lRet := .F.

	ElseIf !ExistCpo( "SA2", cFornecedor + cLoja )
		lRet := .F.

	ElseIf Empty( cNatureza )
		F0192709( "Natureza é obrigatória.", "Informe a natureza do título a pagar." )
		lRet := .F.

	ElseIf !ExistCpo( "SED", cNatureza )
		lRet := .F.

	ElseIf !F0192704( nValor, nSalTit )
		lRet := .F.

	ElseIf nValor <= 0
		F0192709( "Valor a enviar ao contas a pagar é obrigatório.", ;
		          "Informe um valor maior que zero." )
		lRet := .F.

	ElseIf Empty( dVencimento )
		F0192709( "Vencimento é obrigatório.", "Informe o vencimento do título a pagar." )
		lRet := .F.

	ElseIf dVencimento < dDataBase
		F0192709( "Vencimento anterior à data base.", "Informe um vencimento igual ou posterior a " + DToC( dDataBase ) + "." )
		lRet := .F.

	ElseIf lBaixaSld .And. Empty( cMotBx )
		F0192709( "Motivo de baixa é obrigatório quando a opção Baixa saldo está marcada.", ;
		          "Informe um motivo de baixa que não movimente banco." )
		lRet := .F.

	ElseIf lBaixaSld .And. !F0192705( cMotBx, Nil )
		lRet := .F.

	ElseIf lBaixaSld .And. ( nSalTit - nValor ) <= 0
		F0192709( "Não há saldo remanescente para baixar.", ;
		          "O valor informado consome todo o saldo do título. Desmarque a opção Baixa saldo." )
		lRet := .F.
	EndIf

Return lRet

/*/{Protheus.doc} F0192713
Motivo de baixa lido de parâmetro (SuperGetMV, padrão DAC) e consistido na F7G.
@type static function
@author Saulo Colpa
@since 11/11/2026
@version 12.1.2510
@param cParam, character, nome do parâmetro (SX6): FS_C019271 ou FS_C019272
@return character, sigla do motivo; vazio se o parâmetro está em branco ou o motivo não está cadastrado
@obs Consiste somente a existência do motivo; não verifica F7G_MOVBCO.
/*/
Static Function F0192713( cParam )
	Local cRet     := ""
	Local nTamMot  := GetSX3Cache( "F7G_SIGLA", "X3_TAMANHO" )
	Local cMotBx   := PadR( AllTrim( SuperGetMV( cParam, .F., MOT_DACAO ) ), nTamMot )
	Local aAreaF7G := F7G->( FWGetArea() )

	If Empty( cMotBx )
		F0192709( "Parâmetro " + cParam + " sem conteúdo.", ;
		          "Informe no parâmetro a sigla do motivo de baixa a ser aplicado pela rotina." )
	Else
		If F0192725( cMotBx )
			cRet := cMotBx
		Else
			F0192709( "Motivo de baixa " + AllTrim( cMotBx ) + " do parâmetro " + cParam + " não cadastrado.", ;
			          "Cadastre o motivo em Motivos de Baixa (FINA490) ou ajuste o parâmetro." )
		EndIf
	EndIf

	FWRestArea( aAreaF7G )

Return cRet

/*/{Protheus.doc} F0192714
Geração de título a receber (NCC) a partir do título a pagar posicionado
(Gera CR), com baixa do valor gerado no título a pagar pelo motivo do
parâmetro FS_C019272, em transação única (F0192717).
@type user function
@author Saulo Colpa
@since 13/11/2026
@version 12.1.2510
@return nil, sem retorno
@obs Chamada pelo item de menu Gera CR do Contas a Pagar (U_xGerCR, F050ROT_PE.PRW), com SE2 posicionado.
@see F0192717
/*/
User Function F0192714()
	Local aArea      := FWGetArea()
	Local aAreaSE2   := SE2->( FWGetArea() )
	Local aDados     := {}
	Local cMotCR     := ""

	If F0192715()
		cMotCR := F0192713( PAR_MOTCR )

		If !Empty( cMotCR )
			aDados := F0192716()

			If Len( aDados ) > 0
				F0192717( aDados, cMotCR )
			EndIf
		EndIf
	EndIf

	FWRestArea( aAreaSE2 )
	FWRestArea( aArea )

Return Nil

/*/{Protheus.doc} F0192715
Consiste o título a pagar posicionado antes de abrir a tela da Gera CR:
fora de alçada de aprovação (E2_XSTAPRO diferente de "P") e com saldo.
@type static function
@author Saulo Colpa
@since 13/11/2026
@version 12.1.2510
@return logical, .T. se o título pode ser utilizado
/*/
Static Function F0192715()
	Local lRet := .T.

	If SE2->E2_XSTAPRO == "P"
		F0192709( "Título em alçada de aprovação.", ;
		          "Aguarde a aprovação do título para gerar o contas a receber." )
		lRet := .F.

	ElseIf SE2->E2_SALDO <= 0
		F0192709( "Título sem saldo em aberto.", ;
		          "Selecione um título a pagar com saldo." )
		lRet := .F.
	EndIf

Return lRet

/*/{Protheus.doc} F0192716
Tela de geração do contas a receber: cliente, loja, natureza (padrão
ES_NATCR), valor, vencimento e histórico.
@type static function
@author Saulo Colpa
@since 13/11/2026
@version 12.1.2510
@return array, vazio se cancelado; senão {cCliente, cLoja, cNatureza, nValor, dVencimento, cHist}
@obs A confirmação é validada por F0192720.
/*/
Static Function F0192716()
	Local aRet        := {}
	Local oDlg
	Local cPictVal    := PesqPict( "SE1", "E1_VALOR" )
	Local cCliente    := Space( TamSX3( "E1_CLIENTE" )[1] )
	Local cLoja       := Space( TamSX3( "E1_LOJA" )[1] )
	Local cNatureza   := PadR( GetMV( "ES_NATCR", .F., "" ), TamSX3( "E1_NATUREZ" )[1] )
	Local nSalTit     := SE2->E2_SALDO
	Local nValor      := 0
	Local dVencimento := CToD( "" )
	Local cHist       := Space( TamSX3( "E1_HIST" )[1] )
	Local lCont       := .F.

	DEFINE DIALOG oDlg TITLE "Geração Contas a Receber" FROM 0, 0 TO 320, 420 PIXEL

	TSay():New( 010, 010, {|| "Cliente" }, oDlg,,,,,, .T.,,, 200, 10 )
	TGet():New( 008, 060, {|u| If( PCount() > 0, cCliente := u, cCliente ) }, oDlg, 050, 010, "@!",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F., "SA1", "cCliente" )

	TSay():New( 025, 010, {|| "Loja" }, oDlg,,,,,, .T.,,, 200, 10 )
	TGet():New( 023, 060, {|u| If( PCount() > 0, cLoja := u, cLoja ) }, oDlg, 020, 010, "@!",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.,, "cLoja" )

	TSay():New( 040, 010, {|| "Natureza" }, oDlg,,,,,, .T.,,, 200, 10 )
	TGet():New( 038, 060, {|u| If( PCount() > 0, cNatureza := u, cNatureza ) }, oDlg, 050, 010, "@!",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F., "SED", "cNatureza" )

	TSay():New( 055, 010, {|| "Valor Título" }, oDlg,,,,,, .T.,,, 200, 10 )
	TGet():New( 053, 060, {|| nSalTit }, oDlg, 050, 010, cPictVal,, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .T., .F.,, "nSalTit" )

	TSay():New( 070, 010, {|| "Valor" }, oDlg,,,,,, .T.,,, 200, 10 )
	TGet():New( 068, 060, {|u| If( PCount() > 0, nValor := u, nValor ) }, oDlg, 050, 010, cPictVal, {|| F0192704( nValor, nSalTit ) }, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.,, "nValor" )

	TSay():New( 070, 120, {|| "Saldo" }, oDlg,,,,,, .T.,,, 200, 10 )
	TGet():New( 068, 140, {|| nSalTit - nValor }, oDlg, 050, 010, cPictVal,, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .T., .F.,, "nSalTit - nValor" )

	TSay():New( 085, 010, {|| "Vencimento" }, oDlg,,,,,, .T.,,, 200, 10 )
	TGet():New( 083, 060, {|u| If( PCount() > 0, dVencimento := u, dVencimento ) }, oDlg, 050, 010, "",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.,, "dVencimento" )

	TSay():New( 100, 010, {|| "Histórico" }, oDlg,,,,,, .T.,,, 200, 10 )
	TGet():New( 098, 060, {|u| If( PCount() > 0, cHist := u, cHist ) }, oDlg, 140, 010, "@!",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.,, "cHist" )

	TButton():New( 120, 010, "Confirmar", oDlg, {|| If( F0192720( cCliente, cLoja, cNatureza, nValor, nSalTit, dVencimento ), Eval( {|| lCont := .T., oDlg:End() } ), Nil ) }, 040, 010,,, .F., .T., .F.,, .F.,,, .F. )
	TButton():New( 120, 060, "Cancelar" , oDlg, {|| oDlg:End() }, 040, 010,,, .F., .T., .F.,, .F.,,, .F. )

	ACTIVATE DIALOG oDlg CENTERED

	If lCont
		aRet := { cCliente, cLoja, cNatureza, nValor, dVencimento, cHist }
	EndIf

Return aRet

/*/{Protheus.doc} F0192717
Processamento da Gera CR: inclusão do título a receber (F0192718) e baixa do
título a pagar (F0192719, histórico "CR" + chave do título a pagar), em
transação única.
@type static function
@author Saulo Colpa
@since 13/11/2026
@version 12.1.2510
@param aDados, array, dados confirmados na tela (retorno de F0192716)
@param cMotCR, character, motivo da baixa do título a pagar
@return logical, .T. se inclusão e baixa foram gravadas
@obs Declara a Private lMsErroAuto usada por F0192718 e F0192719.
/*/
Static Function F0192717( aDados, cMotCR )
	Local lRet        := .F.
	Local cCliente    := aDados[1]
	Local cLoja       := aDados[2]
	Local cNatureza   := aDados[3]
	Local nValor      := aDados[4]
	Local dVencimento := aDados[5]
	Local cHist       := aDados[6]
	Local nRecSE2     := SE2->( Recno() )
	Local cChaveCR    := ""

	Private lMsErroAuto := .F.

	BEGIN TRANSACTION

		cChaveCR := F0192718( cCliente, cLoja, cNatureza, nValor, dVencimento, cHist )
		lRet     := !Empty( cChaveCR )

		If lRet
			SE2->( DbGoTo( nRecSE2 ) )
			lRet := F0192719( cMotCR, nValor, "CR" + SE2->( E2_PREFIXO + E2_NUM + E2_PARCELA + E2_TIPO ) )
		EndIf

		If !lRet
			DisarmTransaction()
		EndIf

	END TRANSACTION

	SE2->( DbGoTo( nRecSE2 ) )

	If lRet
		MsgInfo( "Processo realizado com sucesso." + CRLF + ;
		         "Título a receber " + AllTrim( cChaveCR ) + " gerado." + CRLF + ;
		         "Valor de " + AllTrim( Transform( nValor, PesqPict( "SE2", "E2_SALDO" ) ) ) + " baixado no título a pagar pelo motivo " + AllTrim( cMotCR ) + ".", ;
		         "Geração Contas a Receber" )
	Else
		F0192709( "Processo não concluído. Nenhuma gravação foi efetuada.", ;
		          "Verifique o erro apresentado, corrija e execute novamente." )
	EndIf

Return lRet

/*/{Protheus.doc} F0192718
Inclusão do título a receber (tipo NCC, forma VEA) via FINA040 (rotina
automática), com filial, prefixo, número e parcela do título a pagar
posicionado e E1_TITPAI = "CP" + chave do título a pagar.
@type static function
@author Saulo Colpa
@since 13/11/2026
@version 12.1.2510
@param cCliente, character, código do cliente
@param cLoja, character, loja do cliente
@param cNatureza, character, natureza do título a receber
@param nValor, numeric, valor do título a receber
@param dVencimento, date, vencimento do título a receber
@param cHist, character, histórico do título a receber
@return character, chave prefixo+número+parcela+tipo do título gerado; vazio em erro
@obs E1_XFIL recebe SubStr(E2_FILORIG, 6, 4). Em sucesso grava o número no parâmetro ES_NUMCP (PutMV). Depende da Private lMsErroAuto de F0192717.
/*/
Static Function F0192718( cCliente, cLoja, cNatureza, nValor, dVencimento, cHist )
	Local cRet       := ""
	Local aAreaSE1   := SE1->( FWGetArea() )
	Local cFil       := SE2->E2_FILIAL
	Local cPrefixo   := SE2->E2_PREFIXO
	Local cNumero    := SE2->E2_NUM
	Local cParcela   := SE2->E2_PARCELA
	Local cTipo      := "NCC"
	Local cChaveCP   := "CP" + SE2->( E2_PREFIXO + E2_NUM + E2_PARCELA + E2_TIPO )
	Local aVetSE1    := {}

	aAdd( aVetSE1, { "E1_FILIAL" , cFil       , Nil } )
	aAdd( aVetSE1, { "E1_NUM"    , cNumero    , Nil } )
	aAdd( aVetSE1, { "E1_PREFIXO", cPrefixo   , Nil } )
	aAdd( aVetSE1, { "E1_PARCELA", cParcela   , Nil } )
	aAdd( aVetSE1, { "E1_TIPO"   , cTipo      , Nil } )
	aAdd( aVetSE1, { "E1_XTPSAP" , ""         , Nil } )
	aAdd( aVetSE1, { "E1_NATUREZ", cNatureza  , Nil } )
	aAdd( aVetSE1, { "E1_CLIENTE", cCliente   , Nil } )
	aAdd( aVetSE1, { "E1_LOJA"   , cLoja      , Nil } )
	aAdd( aVetSE1, { "E1_EMISSAO", dDataBase  , Nil } )
	aAdd( aVetSE1, { "E1_VENCTO" , dVencimento, Nil } )
	aAdd( aVetSE1, { "E1_VALOR"  , nValor     , Nil } )
	aAdd( aVetSE1, { "E1_HIST"   , cHist      , Nil } )
	aAdd( aVetSE1, { "E1_TITPAI" , cChaveCP   , Nil } )
	aAdd( aVetSE1, { "E1_XFORMA" , "VEA"      , Nil } )
	aAdd( aVetSE1, { "E1_XEMP"   , cFil       , Nil } )
	aAdd( aVetSE1, { "E1_XFIL"   , SubStr( SE2->E2_FILORIG, 6, 4 ), Nil } )

	lMsErroAuto := .F.
	MSExecAuto( {|x, y| FINA040( x, y ) }, aVetSE1, 3 )

	If lMsErroAuto
		MostraErro()
	Else
		cRet := cPrefixo + cNumero + cParcela + cTipo
		PutMV( "ES_NUMCP", cNumero )
	EndIf

	FWRestArea( aAreaSE1 )

Return cRet

/*/{Protheus.doc} F0192719
Baixa do título a pagar posicionado via FINA080 (rotina automática), sem
informar banco, agência ou conta, com data de baixa e de crédito na data base.
@type static function
@author Saulo Colpa
@since 13/11/2026
@version 12.1.2510
@param cMotBx, character, motivo da baixa (sigla F7G)
@param nValBx, numeric, valor a baixar
@param cHist, character, histórico da baixa (ajustado ao tamanho de E5_HISTOR)
@return logical, .T. se a baixa foi gravada
@obs A existência de movimento bancário depende do cadastro do motivo do parâmetro FS_C019272 (F7G_MOVBCO), que não é consistido aqui nem em F0192713.
@obs Carrega as perguntas FINA080 (AcessaPerg) antes da rotina automática. Depende da Private lMsErroAuto de F0192717.
/*/
Static Function F0192719( cMotBx, nValBx, cHist )
	Local lRet   := .F.
	Local aBaixa := {}

	aAdd( aBaixa, { "E2_PREFIXO"  , SE2->E2_PREFIXO, Nil } )
	aAdd( aBaixa, { "E2_NUM"      , SE2->E2_NUM    , Nil } )
	aAdd( aBaixa, { "E2_PARCELA"  , SE2->E2_PARCELA, Nil } )
	aAdd( aBaixa, { "E2_TIPO"     , SE2->E2_TIPO   , Nil } )
	aAdd( aBaixa, { "AUTMOTBX"    , cMotBx         , Nil } )
	aAdd( aBaixa, { "AUTDTBAIXA"  , dDataBase      , Nil } )
	aAdd( aBaixa, { "AUTDTCREDITO", dDataBase      , Nil } )
	aAdd( aBaixa, { "AUTHIST"     , PadR( cHist, TamSX3( "E5_HISTOR" )[1] ), Nil } )
	aAdd( aBaixa, { "AUTVLRPG"    , nValBx         , Nil } )
	aAdd( aBaixa, { "AUTVALREC"   , nValBx         , Nil } )

	AcessaPerg( "FINA080", .F. )

	lMsErroAuto := .F.
	MSExecAuto( {|x, y| FINA080( x, y ) }, aBaixa, 3 )

	If lMsErroAuto
		MostraErro()
	Else
		lRet := .T.
	EndIf

Return lRet

/*/{Protheus.doc} F0192720
Validação da confirmação da tela de geração do contas a receber: cliente/loja
e natureza obrigatórios e existentes, valor maior que zero e dentro do saldo,
vencimento informado e não anterior à data base.
@type static function
@author Saulo Colpa
@since 13/11/2026
@version 12.1.2510
@param cCliente, character, código do cliente
@param cLoja, character, loja do cliente
@param cNatureza, character, natureza do título a receber
@param nValor, numeric, valor a enviar ao contas a receber
@param nSalTit, numeric, saldo do título a pagar
@param dVencimento, date, vencimento do título a receber
@return logical, .T. se a tela pode ser confirmada
/*/
Static Function F0192720( cCliente, cLoja, cNatureza, nValor, nSalTit, dVencimento )
	Local lRet := .T.

	If Empty( cCliente ) .Or. Empty( cLoja )
		F0192709( "Cliente e loja são obrigatórios.", "Informe o cliente e a loja do título a receber." )
		lRet := .F.

	ElseIf !ExistCpo( "SA1", cCliente + cLoja )
		lRet := .F.

	ElseIf Empty( cNatureza )
		F0192709( "Natureza é obrigatória.", "Informe a natureza do título a receber." )
		lRet := .F.

	ElseIf !ExistCpo( "SED", cNatureza )
		lRet := .F.

	ElseIf !F0192704( nValor, nSalTit )
		lRet := .F.

	ElseIf nValor <= 0
		F0192709( "Valor a enviar ao contas a receber é obrigatório.", ;
		          "Informe um valor maior que zero." )
		lRet := .F.

	ElseIf Empty( dVencimento )
		F0192709( "Vencimento é obrigatório.", "Informe o vencimento do título a receber." )
		lRet := .F.

	ElseIf dVencimento < dDataBase
		F0192709( "Vencimento anterior à data base.", "Informe um vencimento igual ou posterior a " + DToC( dDataBase ) + "." )
		lRet := .F.
	EndIf

Return lRet

/*/{Protheus.doc} F0192727
Histórico da baixa do valor enviado ao contas a pagar, que liga a baixa do
título a receber ao título a pagar gerado: "CP" + prefixo + número + parcela +
tipo + fornecedor + loja do título a pagar (chave completa do índice 1 da SE2).
@type static function
@author Saulo Colpa
@since 30/11/2026
@version 12.1.2510
@param cChaveCP, character, prefixo + número + parcela + tipo do título a pagar (retorno de F0192707)
@param cFornecedor, character, fornecedor do título a pagar
@param cLoja, character, loja do título a pagar
@return character, histórico da baixa
@obs Lido no cancelamento da baixa pelos pontos de entrada FA070CA4 e FA070CAN, que localizam o título a pagar pela chave completa.
@obs A chave é ajustada ao tamanho dos campos da SE2 para que fornecedor e loja fiquem sempre na mesma posição.
@obs Se o conteúdo não couber em E5_HISTOR, grava somente "CP" + chave, sem fornecedor e loja.
/*/
Static Function F0192727( cChaveCP, cFornecedor, cLoja )
	Local nTamCP := Len( SE2->( E2_PREFIXO + E2_NUM + E2_PARCELA + E2_TIPO ) )
	Local cRet   := PFX_VINCP + PadR( cChaveCP, nTamCP ) + PadR( cFornecedor, TamSX3( "E2_FORNECE" )[1] ) + PadR( cLoja, TamSX3( "E2_LOJA" )[1] )

	If Len( cRet ) > TamSX3( "E5_HISTOR" )[1]
		cRet := PFX_VINCP + cChaveCP
	EndIf

Return cRet

/*/{Protheus.doc} F0192723
Pré-validação da exclusão manual, pelo Contas a Pagar, de título gerado pela
Gera CP do Contas a Receber (E2_XCR preenchido). Executada antes da abertura
da tela de exclusão.
@type user function
@author Saulo Colpa
@since 23/11/2026
@version 12.1.2510
@return logical, .T. permite prosseguir
@obs Chamada pelo ponto de entrada FA050UPD, que também é executado na inclusão e na alteração: a regra só atua com FA050DELET na pilha de chamadas.
@obs Não atua em rotina automática (lF050Auto), nem com U_FA070CAN ou U_J01DCPAG na pilha (exclusão do título a pagar feita pelo cancelamento da baixa a receber).
/*/
User Function F0192723()
	Local lRet    := .T.
	Local lManual := !( Type( "lF050Auto" ) == "L" .And. lF050Auto )
	Local cTitCR  := ""

	If lManual .And. FWIsInCallStack( "FA050DELET" ) .And. ;
	   !FWIsInCallStack( "U_FA070CAN" ) .And. !FWIsInCallStack( "U_J01DCPAG" ) .And. ;
	   SE2->( !Eof() ) .And. !Empty( SE2->E2_XCR )

		cTitCR := AllTrim( SE2->E2_XCR )

		F0192709( "Título gerado pela funcionalidade Gera CP do Contas a Receber (origem: " + cTitCR + "). Não pode ser excluído pelo Contas a Pagar.", ;
		          "Cancele a baixa correspondente no título a receber de origem, em Contas a Receber > Canc. Baixa. O título a pagar é excluído automaticamente." )
		lRet := .F.
	EndIf

Return lRet

/*/{Protheus.doc} F0192725
Posiciona o motivo de baixa na F7G (índice 1: F7G_FILIAL + F7G_SIGLA) pela
sigla informada, completada até o tamanho de F7G_SIGLA, na filial corrente.
@type static function
@author Saulo Colpa
@since 23/11/2026
@version 12.1.2510
@param cMotBx, character, sigla do motivo de baixa
@return logical, .T. se o motivo foi encontrado na filial corrente
@obs Não salva nem restaura a área da F7G: o chamador é responsável por isso e pode ler os campos do registro posicionado após o retorno.
/*/
Static Function F0192725( cMotBx )
	Local lRet := .F.

	F7G->( DbSetOrder( 1 ) ) // F7G_FILIAL + F7G_SIGLA
	lRet := F7G->( DbSeek( FWxFilial( "F7G" ) + PadR( cMotBx, GetSX3Cache( "F7G_SIGLA", "X3_TAMANHO" ) ) ) )

Return lRet

/*/{Protheus.doc} F0192726
Valor formatado com a máscara de E1_SALDO, sem espaços, para mensagens.
@type static function
@author Saulo Colpa
@since 23/11/2026
@version 12.1.2510
@param nValor, numeric, valor a formatar
@return character, valor formatado
/*/
Static Function F0192726( nValor )
	Local cRet := ""

	cRet := AllTrim( Transform( nValor, PesqPict( "SE1", "E1_SALDO" ) ) )

Return cRet
