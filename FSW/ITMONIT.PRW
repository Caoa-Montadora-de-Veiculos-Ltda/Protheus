#include "protheus.ch"

// ITMONIT()
// Exibe uma interface de consulta dos títulos associados aos borderôs informados,
// permitindo a visualização detalhada de informações como número do título, valor,
// datas de emissão, vencimento e pagamento, além da parcela.
//
User Function ITMONIT(aRet, dDtPgto, cTipoAgrup, aChavesSel)
	Local _stru:={}
	Local aCpoBro := {}
	Local oDlg
	Local aCores := {}
	Local oTmpTab1

	Private lInverte := .F.
	Private cMark   := GetMark()
	Private oMark

	//Cria um arquivo de Apoio
	AADD(_stru,{"OK"           ,"C"	,2		,0		})
    AADD(_stru,{"NPROPOSTA"    ,"C"	,6		,0		}) //<== Inserido por Rodrigo Salomão 13/10/2025 
    AADD(_stru,{"MODPGTO"      ,"C"	,2		,0		}) //<== Inserido por Rodrigo Salomão 13/10/2025 
    //AADD(_stru,{"NBORDERO"     ,"C"	,6		,0		}) //<== Comentado por Rodrigo Salomão 13/10/2025 
	AADD(_stru,{"NTITULO"      ,"C"	,9		,0		})
    AADD(_stru,{"PARCELA"      ,"C"	,3		,0		}) //    Adicionando a coluna PARCELA
    AADD(_stru,{"NFATURA"      ,"C"	,6		,0		}) //<== Inserido por Rodrigo Salomão 13/10/2025 
	AADD(_stru,{"FORNECE"      ,"C"	,6		,0		}) //<== Inserido por Rodrigo Salomão 13/10/2025 
	AADD(_stru,{"LOJA"         ,"C"	,2		,0		})
	AADD(_stru,{"NOME"         ,"C"	,40		,0		})
	AADD(_stru,{"VTITULO"      ,"N"	,17		,2		})
	AADD(_stru,{"DTEMISSAO"    ,"D"	,8		,0		})
	AADD(_stru,{"DTVENC"       ,"D"	,8		,0		})
	AADD(_stru,{"DTPAG"        ,"D"	,8		,0		})
	AADD(_stru,{"BANCO"        ,"C"	,3		,0		}) 
	AADD(_stru,{"AGENCIA"      ,"C"	,5		,0		}) 
	AADD(_stru,{"CONTA"        ,"C"	,14		,0		}) 
    AADD(_stru,{"CODBAR"       ,"C"	,44		,0		}) 
	AADD(_stru,{"APROVA"       ,"C"	,40		,0		}) 
	AADD(_stru,{"DATAHORA"     ,"C"	,21		,0		}) 
	U_CriaTabelaTemp(@oTmpTab1, "ITBR", _stru, Nil)

	Analit(aRet, dDtPgto,,,cTipoAgrup, aChavesSel)

	//Define as cores dos itens de legenda.
	aCores := {}

	//Define quais colunas (campos da ITBR) serao exibidas na MsSelect
	aCpoBro	:= {{ "NPROPOSTA"	,, "Nº Proposta"     		,"@!"},; //<== Inserido por Rodrigo Salomão 13/10/2025 
                { "MODPGTO"  	,, "Mod. Pagto. "     		,"@!"},; //<== Inserido por Rodrigo Salomão 13/10/2025 
                ;//{ "NBORDERO"	,, "Nº Borderô"     		,"@!"},; //<== Comentado por Rodrigo Salomão 13/10/2025 
				{ "NTITULO"		,, "Nº Titulo"          	,"@!"},;
                { "PARCELA"     ,, "Parcela"                ,"@!"},; //  Adicionando a coluna de parcela
                { "NFATURA"     ,, "Nº Fatura"              ,"@!"},; //<== Inserido por Rodrigo Salomão 13/10/2025 
                { "FORNECE"     ,, "Fornecedor"             ,"@!"},; //<== Inserido por Rodrigo Salomão 13/10/2025 
				{ "LOJA"		,, "Loja"               	,"@!"},;
				{ "NOME"		,, "Fornecedor"         	,"@X"},;
				{ "VTITULO"		,, "Vlr Título"         	,"@E 999,999,999.99"},;
				{ "DTEMISSAO"	,, "Emissão"    	        ,""  },;
				{ "DTVENC"		,, "Vencimento"         	,""  },;
				{ "DTPAG"		,, "Data Pagto."            ,""  },;
				{ "BANCO"		,, "Banco"                  ,"@!"},; 
				{ "AGENCIA"		,, "Agencia"                ,"@!"},; 
				{ "CONTA"		,, "Conta"                  ,"@!"},; 
                { "CODBAR"		,, "Cod Barras"             ,"@!"},; 
				{ "APROVA"		,, "Aprovadores"            ,"@!"},; 
				{ "DATAHORA"    ,, "Data/hora de Aprovação" ,"@!"}}  

	//Cria uma Dialog
	DEFINE MSDIALOG oDlg TITLE "Itens do Borderô" From 9,0 To 630,1200 PIXEL
	DbSelectArea("ITBR")
	DbGotop()
	@002,025 BUTTON "Fechar" SIZE 060, 015 PIXEL OF oDlg ACTION (oDlg:End())

	//Cria a MsSelect
	oMark := MsSelect():New("ITBR","","",aCpoBro,@lInverte,@cMark,{30,1,300,600},,,,,aCores)
	oMark:bMark := {| | Disp()} //Exibe a Dialog
	ACTIVATE MSDIALOG oDlg CENTERED //ON INIT EnchoiceBar(oDlg,{|| oDlg:End()},{|| oDlg:End()})   //Fecha a Area e elimina os arquivos de apoio criados em disco.

//	ITBR->(DbCloseArea())
//	Iif(File(cArq + GetDBExtension()),FErase(cArq  + GetDBExtension()) ,Nil)
	If ValType(oTmpTab1)	==	"O"
		oTmpTab1:Delete() //Exclui a temporária
	Endif

Return //Funcao executada ao Marcar/Desmarcar um registro.

// Alterna a marcação (check/uncheck) de um registro na tabela temporária ITBR na interface MsSelect.
Static Function Disp()
	RecLock("ITBR",.F.)
	If Marked("OK")
		ITBR->OK := cMark
	Else
		ITBR->OK := ""
	Endif
	MSUNLOCK()
	oMark:oBrowse:Refresh()
Return()

// Analit(aBord, dDtPgto, dDtpgftd, dDtpgfta)
// Função responsável por consultar os títulos associados aos borderôs informados,
// aplicando filtros por datas e preenchendo a tabela temporária ITBR com os resultados.
//
// Parâmetros:
// - aBord     : Array contendo os borderôs selecionados (formato: {{NumBor, Filial}, ...}).
// - dDtPgto   : Data única de pagamento, caso usada como filtro direto.
// - dDtpgftd  : Data inicial para filtro de pagamento futuro (opcional).
// - dDtpgfta  : Data final para filtro de pagamento futuro (opcional).
//
// Funcionalidade:
// 1. Verifica se há borderôs no array recebido. Se estiver vazio, exibe mensagem e encerra.
// 2. Para cada borderô:
//    - Monta uma query SQL unindo tabelas SE2 (títulos) e SEA (pagamentos).
//    - Aplica filtros de exclusão lógica, filial, número do borderô e, se necessário, parcela.
//    - Aplica filtros de data:
//         • Se as datas dDtpgftd e dDtpgfta estiverem preenchidas, usa um intervalo.
//         • Senão, filtra diretamente pela dDtPgto (se fornecida).
//    - Executa a query e percorre os resultados:
//         • Garante que cada título seja processado apenas uma vez.
//         • Soma o valor total de títulos processados.
//         • Preenche os campos da tabela temporária ITBR, incluindo o campo adicional "PARCELA".
// 3. Após o processamento, fecha a área de trabalho da query.
Static Function Analit(aBord, dDtPgto, dDtpgftd, dDtpgfta, cTipoAgrup, aChavesSel)  
    Local cQ := ""
    Local nVlr := 0
    Local qtdBor := {}
    Local QBOR := NIL
    Local cFiltroChaves := ""
    Local X
    Local lTemTit := .F.

    // Verifica se há borderôs selecionados
    If Len(aBord) == 0
        MsgStop("Nenhum borderô selecionado. Por favor, selecione um antes de continuar.", "Aviso")
        Return
    EndIf

    FOR X := 1 TO LEN(aBord)
        cQ := " SELECT SE2.E2_NUMBOR, SE2.E2_NUM, SE2.E2_LOJA, SE2.E2_NOMFOR, "
        cQ += " SE2.E2_VALOR, SE2.E2_EMISSAO, SE2.E2_VENCTO, SEA.EA_XDTPAG, SE2.E2_PARCELA, "
        cQ += " SE2.E2_FORBCO, SE2.E2_FORAGE, SE2.E2_FAGEDV, SE2.E2_FORCTA, SE2.E2_FCTADV, SE2.E2_CODBAR, "
        
        ///Inserido por Rodrigo Salomão 13/10/2025 ///INICIO///
        cQ += " SEA.EA_PORTADO, SEA.EA_AGEDEP, SEA.EA_NUMCON, SEA.EA_MODELO, SE2.E2_FORNECE, SE2.E2_FATURA, "
        cQ += " SEA.EA_APROVAD, SEA.EA_DTAPROV "
        ///Inserido por Rodrigo Salomão 13/10/2025 ///FINAL///

        cQ += " FROM " + RetSqlName("SE2") + " SE2 "
        cQ += " INNER JOIN " + RetSqlName("SEA") + " SEA ON SE2.E2_NUMBOR = SEA.EA_NUMBOR "
        cQ += " AND E2_NUM = EA_NUM AND EA_PARCELA = E2_PARCELA AND EA_FILIAL = E2_FILIAL " //Inserido por Rodrigo Salomao 21/10/2025
        cQ += " AND EA_FORNECE = E2_FORNECE AND EA_LOJA = E2_LOJA "  //Inserido por Rodrigo Salomao 21/10/2025
        cQ += " WHERE SE2.D_E_L_E_T_ = ' ' "
        cQ += " AND SEA.D_E_L_E_T_ = ' ' "
        cQ += " AND SEA.EA_FILIAL = '"+aBord[X,2]+"' "

        // **Aplica o filtro de parcela SOMENTE quando existir**
        cQ += " AND (SE2.E2_PARCELA IS NULL OR SE2.E2_PARCELA = '' OR SE2.E2_PARCELA = SEA.EA_PARCELA) "

        // Considera as datas de pagamento futuro se informadas
        IF !Empty(dDtpgftd) .AND. !Empty(dDtpgfta)
            cQ += " AND SEA.EA_XDTPAG BETWEEN '" + DtoS(dDtpgftd) + "' AND '" + DtoS(dDtpgfta) + "' "
        ELSEIF !Empty(dDtPgto)
            cQ += " AND SEA.EA_XDTPAG = '" + DtoS(dDtPgto) + "' "
        ENDIF

        cFiltroChaves := U_MontaFiltroChaves(aChavesSel, cTipoAgrup)
        If cTipoAgrup <> "ALL" .AND. !Empty(cFiltroChaves)
            // IMPORTANTE: Adiciona a cláusula WHERE que restringe os títulos.
            cQ += " AND (" + cFiltroChaves + ")"
        Endif

        cQ += " AND SEA.EA_NUMBOR = '"+aBord[X,1]+"' "
        cQ += " ORDER BY SE2.E2_NUMBOR, SE2.E2_NUM "  // Ordenação para garantir exibição correta

        //Gerando o arquivo de log
        cArquivo  := "C:\temp\query_sql.txt"  // inserido por Rodrigo para testes
        MemoWrite(cArquivo, cQ) // inserido por Rodrigo para testes

        cQ := ChangeQuery(cQ)
        QBOR := MPSysOpenQuery(cQ)

        // Verifica se a consulta foi executada corretamente
        If QBOR == NIL
            MsgInfo("Erro ao executar a consulta SQL. Verifique os dados informados.", "Erro")
            Loop
        EndIf

        If !(QBOR)->(EOF())
            While !(QBOR)->(EOF())
                // Garante que o título só seja adicionado uma vez
                //If ascan(qtdBor, (QBOR)->E2_NUMBOR + (QBOR)->E2_NUM) == 0    //Retirado por Rodrigo Salomao 21/10/2025
                   //aAdd(qtdBor, (QBOR)->E2_NUMBOR + (QBOR)->E2_NUM)    //Retirado por Rodrigo Salomao 21/10/2025
                    
                    nVlr += (QBOR)->E2_VALOR
                    RecLock("ITBR", .T.)
                    ITBR->NPROPOSTA := (QBOR)->E2_NUMBOR            //<== Inserido por Rodrigo Salomão 13/10/2025 
                    ITBR->MODPGTO   := (QBOR)->EA_MODELO            //<== Inserido por Rodrigo Salomão 13/10/2025 
                    //ITBR->NBORDERO  := (QBOR)->E2_NUMBOR          //<== Comentado por Rodrigo Salomão 13/10/2025 
                    ITBR->NTITULO   := (QBOR)->E2_NUM
                    ITBR->PARCELA   := (QBOR)->E2_PARCELA // ?? Adicionando a parcela no preenchimento
                    ITBR->NFATURA   := (QBOR)->E2_FATURA            //<== Inserido por Rodrigo Salomão 13/10/2025 
                    ITBR->FORNECE   := (QBOR)->E2_FORNECE           //<== Inserido por Rodrigo Salomão 13/10/2025 
                    ITBR->LOJA      := (QBOR)->E2_LOJA
                    ITBR->NOME      := (QBOR)->E2_NOMFOR
                    ITBR->VTITULO   := (QBOR)->E2_VALOR
                    ITBR->DTEMISSAO := StoD((QBOR)->E2_EMISSAO)
                    ITBR->DTVENC    := StoD((QBOR)->E2_VENCTO)
                    ITBR->DTPAG     := StoD((QBOR)->EA_XDTPAG)
                    ITBR->BANCO     := (QBOR)->E2_FORBCO 
                    ITBR->AGENCIA   := (QBOR)->E2_FORAGE 
                    ITBR->CONTA     := IIF(EMPTY((QBOR)->E2_FCTADV),(QBOR)->E2_FORCTA,Alltrim((QBOR)->E2_FORCTA)+"-"+(QBOR)->E2_FCTADV)
                    ITBR->APROVA    := (QBOR)->EA_APROVAD
                    ITBR->CODBAR    := (QBOR)->E2_CODBAR
                    ITBR->DATAHORA  := (QBOR)->EA_DTAPROV
                    MsunLock()
                //EndIf
                (QBOR)->(DbSkip())
            End
            lTemTit := .T.
        EndIf

        If !lTemTit
            MsgInfo("Não foram localizados títulos para este borderô! Verifique os campos informados.", "Aviso")
        EndIf

        // Fecha a área de trabalho após processar os dados
        If QBOR != NIL
            (QBOR)->(DbCloseArea())
        EndIf
    NEXT

    nTotsBor := Transform(nVlr, "@E 999,999,999.99")
    nQtdsBor := LEN(qtdBor)

Return  


/*
TESTE EM DEBUG DA MUDANÇA CRIATRAB PARA FWTEMPORARYTABLE
*/
/*
User Function DBG_CriaTabelaTemp()

	RpcSetType(2)
	RpcSetEnv("01","2010022001")

    U_ITMONIT({}, DATE(), "", {})

Return Nil
*/
