
#include "protheus.ch"
#INCLUDE "TOPCONN.CH"

//-------------------------------------------------------------------
/*/{Protheus.doc} CAFINA04
Tela de Exclusão de Títulos de borderôs - Botão Excluir Títulos | Cockpit de Pagamentos.
Permite visualizar e rejeitar títulos específicos de borderôs selecionados.

@type User Function
@author João Victor Guimarães / Rodrigo Salomão / Equipe
@since 01/02/2024
@version 2.1
@param aRet, Array, Lista de borderôs selecionados.
@param dDtPgto, Date, Data de pagamento para filtro.
@param cTipoAgrup, Character, Tipo de agrupamento ("FORN", "MOD", "ALL").
@param aChavesSel, Array, Lista de chaves selecionadas para filtro.
/*/
//-------------------------------------------------------------------
User Function CAFINA04(aRet, dDtPgto, cTipoAgrup, aChavesSel)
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
	AADD(_stru,{"NBORDERO"     ,"C"	,6		,0		})
	AADD(_stru,{"NTITULO"      ,"C"	,9		,0		})
	AADD(_stru,{"PREFIXO"      ,"C"	,3		,0		}) // Adicionado por RODRIGO
	AADD(_stru,{"TIPO"         ,"C"	,3		,0		}) // Adicionado por RODRIGO
	AADD(_stru,{"LOJA"         ,"C"	,2		,0		})
	AADD(_stru,{"NOME"         ,"C"	,40		,0		})
	AADD(_stru,{"CODFORNEC"    ,"C"	,6		,0		}) // Adicionado por RODRIGO
	AADD(_stru,{"VTITULO"      ,"N"	,17		,2		})
	AADD(_stru,{"DTEMISSAO"    ,"D"	,8		,0		})
	AADD(_stru,{"DTVENC"       ,"D"	,8		,0		})
	AADD(_stru,{"DTPAG"        ,"D"	,8		,0		})
    AADD(_stru,{"PARCELA"      ,"C"	,2		,0		})  //  Adicionando a coluna PARCELA
	U_CriaTabelaTemp(@oTmpTab1, "ITBR", _stru, Nil)

	Analit(aRet, dDtPgto, cTipoAgrup, aChavesSel)

	//Define as cores dos itens de legenda.
	aCores := {}

	//Define quais colunas (campos da ITBR) serao exibidas na MsSelect
	aCpoBro	:= {{ "OK"			,, ""       	            ,"@!"},;
                { "NBORDERO"	,, "N. Bordero"             ,"@!"},;
		        { "NTITULO"		,, "N. Titulo"              ,"@!"},;
		        { "PREFIXO"		,, "PREFIXO"          	    ,"@!"},;//Adicionado por RODRIGO
		        { "TIPO"		,, "Tipo"          	        ,"@!"},;//Adicionado por RODRIGO
                { "PARCELA"     ,, "Parcela"                ,"@!"},;//  Adicionando a coluna de parcela
		        { "LOJA"		,, "Loja"               	,"@!"},;
		        { "NOME"		,, "Fornecedor"         	,"@X"},;
		        { "CODFORNEC"	,, "Cod Fornecedor"         ,"@X"},;//Adicionado por RODRIGO
		        { "VTITULO"		,, "Vlr Titulo"             ,"@E 999,999,999.99"},;
		        { "DTEMISSAO"	,, "Data de Emissao"      ,""},;
		        { "DTVENC"		,, "Vencimento"             ,""},;
		        { "DTPAG"		,, "Data de Pagamento"      ,""}}

	//Cria uma Dialog
	DEFINE MSDIALOG oDlg TITLE "Itens do Bordero" From 9,0 To 630,900 PIXEL
	DbSelectArea("ITBR")
	DbGotop()
	@002,025 BUTTON "Rejeitar" SIZE 060, 015 PIXEL OF oDlg ACTION (CAFINEX(oDlg))
	@002,100 BUTTON "Fechar"  SIZE 060, 015 PIXEL OF oDlg ACTION (oDlg:End())
	@002,180 BUTTON "Marque/Desmarque" SIZE 100, 015 PIXEL OF oDlg ACTION (ToggleMarkAll())

	//Cria a MsSelect
	oMark := MsSelect():New("ITBR","OK","",aCpoBro,@lInverte,@cMark,{30,1,300,450},,,,,aCores)
	oMark:bMark := {| | Disp()} //Exibe a Dialog
	ACTIVATE MSDIALOG oDlg CENTERED

//	ITBR->(DbCloseArea())
//	Iif(File(cArq + GetDBExtension()),FErase(cArq  + GetDBExtension()) ,Nil)
	If ValType(oTmpTab1)	==	"O"
		oTmpTab1:Delete() //Exclui a temporária
	Endif

Return

// Funcao executada ao Marcar/Desmarcar um registro.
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

//-------------------------------------------------------------------
/*/{Protheus.doc} ToggleMarkAll
Alterna a marcação de todos os registros da área de trabalho "ITBR".
Se houver algum item marcado, desmarca todos. Caso contrário, marca todos.

@type Static Function
@author João Victor Guimarães
@since 01/02/2024
/*/
//-------------------------------------------------------------------
Static Function ToggleMarkAll()
    Local lAnyMarked := .F.

    ITBR->(DbGoTop())

    // Verifica se hï¿½ algum item marcado
    While !ITBR->(EOF())
        If ITBR->OK == cMark
            lAnyMarked := .T.
            Exit
        EndIf
        ITBR->(DbSkip())
    EndDo

    // Define a nova aï¿½ï¿½o com base na verificaï¿½ï¿½o anterior
    ITBR->(DbGoTop())
    While !ITBR->(EOF())
        RecLock("ITBR", .F.)
        If lAnyMarked
            ITBR->OK := ""   // Desmarca todos se houver pelo menos um marcado
        Else
            ITBR->OK := cMark // Marca todos se nenhum estiver marcado
        EndIf
        MSUnlock()
        ITBR->(DbSkip())
    EndDo

    ITBR->(DbGoTop()) //  Volta ao topo apï¿½s a marcaï¿½ï¿½o
    oMark:oBrowse:Refresh() // Atualiza a exibiï¿½ï¿½o da MsSelect
Return

//-------------------------------------------------------------------
/*/{Protheus.doc} Analit
Carrega os títulos vinculados aos borderôs selecionados, aplicando filtros
de data e de agrupamento (Fornecedor/Modalidade) na consulta SQL.

@type Static Function
@author João Victor Guimarães / Rodrigo Salomão
@since 01/02/2024
@param aBord, Array, Lista de borderôs.
@param dDtPgto, Date, Data de pagamento.
@param cTipoAgrup, Character, Tipo de agrupamento.
@param aChavesSel, Array, Chaves selecionadas para filtro.
/*/
//-------------------------------------------------------------------
Static Function Analit(aBord, dDtPgto, cTipoAgrup, aChavesSel)
    Local cQ := ""
    Local nVlr := 0
    Local qtdBor := {}
    Local QBOR := NIL
    Local X, nY
    Local cFiltroExtra := "" 
    Local lEncontrou   := .F. // Controle de UX

    // Verifica se há borderôs selecionados
    If Len(aBord) == 0
        MsgStop("Nenhum bordero selecionado.", "Aviso")
        Return
    EndIf

    If ValType(cTipoAgrup) == "C" .AND. ValType(aChavesSel) == "A"
        If cTipoAgrup == "FORN" .AND. Len(aChavesSel) > 0
            cFiltroExtra += " AND ("
            For nY := 1 To Len(aChavesSel)
                cFiltroExtra += " (E2.E2_FORNECE = '" + AllTrim(aChavesSel[nY][1]) + "' AND E2.E2_LOJA = '" + AllTrim(aChavesSel[nY][2]) + "') OR "
            Next
            cFiltroExtra := SubStr(cFiltroExtra, 1, Len(cFiltroExtra) - 4) // Remove último OR
            cFiltroExtra += ") "

        ElseIf cTipoAgrup == "MOD" .AND. Len(aChavesSel) > 0
            cListaMod := ""
            For nY := 1 To Len(aChavesSel)
                cListaMod += "'" + AllTrim(aChavesSel[nY][1]) + "',"
            Next
            If !Empty(cListaMod)
                cListaMod := SubStr(cListaMod, 1, Len(cListaMod) - 1) 
                cFiltroExtra += " AND EA.EA_MODELO IN (" + cListaMod + ") "
            EndIf
        EndIf
    EndIf

    FOR X := 1 TO LEN(aBord)
    
        // MELHORIA 1: Trazendo RECNO e garantindo campos chaves
        cQ := " SELECT E2.R_E_C_N_O_ AS RECSE2, E2.E2_FILIAL, "
        cQ += "     E2.E2_NUMBOR, E2.E2_PREFIXO, E2.E2_NUM, E2.E2_FORNECE, E2.E2_LOJA, E2.E2_NOMFOR, "
        cQ += "     E2.E2_VALOR, E2.E2_EMISSAO, E2.E2_VENCTO, EA.EA_XDTPAG, E2.E2_TIPO, E2.E2_PARCELA "
        cQ += " FROM " + RetSqlName("SE2") + " E2 "
        cQ += " INNER JOIN " + RetSqlName("SEA") + " EA "
        
        // CORREÇÃO 2: JOIN Robustecido (Filial + Borderô + Título)
        cQ += " ON  E2.E2_FILIAL = EA.EA_FILIAL "
        cQ += "     AND E2.E2_NUMBOR = EA.EA_NUMBOR "
        cQ += "     AND E2.E2_NUM = EA.EA_NUM "
        cQ += "     AND E2.E2_PREFIXO = EA.EA_PREFIXO " 
        
        cQ += " WHERE E2.D_E_L_E_T_ = ' ' "
        cQ += " AND EA.D_E_L_E_T_ = ' ' "
        
        // Filtra pelo Borderô E Filial do array passado
        cQ += " AND EA.EA_FILIAL = '"+aBord[X,2]+"' "
        cQ += " AND EA.EA_NUMBOR = '"+aBord[X,1]+"' "

        // CORREÇÃO 3: Filtro de parcela mais seguro para bancos SQL/Oracle
        //cQ += " AND (E2.E2_PARCELA = '' OR E2.E2_PARCELA = ' ' OR E2.E2_PARCELA = EA.EA_PARCELA) "

        // Filtro de Data (Se existir)
        IF !Empty(dDtPgto)
            cQ += " AND EA.EA_XDTPAG = '" + DtoS(dDtPgto) + "' "
        ENDIF

        // Aplica Filtro Extra (Fornecedor ou Modelo)
        cQ += cFiltroExtra

        cQ += " ORDER BY E2.E2_NUM "

        cQ := ChangeQuery(cQ)
        QBOR := MPSysOpenQuery(cQ)

        If QBOR == NIL
            Loop
        EndIf

        If !(QBOR)->(EOF())
            lEncontrou := .T.

            While !(QBOR)->(EOF())
                If ascan(qtdBor, (QBOR)->E2_NUMBOR) == 0
                    aAdd(qtdBor, (QBOR)->E2_NUMBOR)
                EndIf
                nVlr += (QBOR)->E2_VALOR
       
                RecLock("ITBR", .T.)
                // MELHORIA 4: Gravando dados técnicos essenciais
                //ITBR->RECSE2    := (QBOR)->RECSE2
                //ITBR->E2_FILIAL := (QBOR)->E2_FILIAL

                ITBR->OK        := cMark 
                ITBR->NBORDERO  := (QBOR)->E2_NUMBOR
                ITBR->NTITULO   := (QBOR)->E2_NUM
                ITBR->PREFIXO   := (QBOR)->E2_PREFIXO
                ITBR->TIPO      := (QBOR)->E2_TIPO
                ITBR->LOJA      := (QBOR)->E2_LOJA
                ITBR->NOME      := (QBOR)->E2_NOMFOR
                ITBR->CODFORNEC := (QBOR)->E2_FORNECE
                ITBR->VTITULO   := (QBOR)->E2_VALOR
                ITBR->DTEMISSAO := StoD((QBOR)->E2_EMISSAO)
                ITBR->DTVENC    := StoD((QBOR)->E2_VENCTO)
                ITBR->DTPAG     := StoD((QBOR)->EA_XDTPAG)
                ITBR->PARCELA   := (QBOR)->E2_PARCELA 

                MsunLock()
                (QBOR)->(DbSkip())
            End
            
            (QBOR)->(DbCloseArea())

        EndIf

        
    NEXT

    If !lEncontrou
        MsgInfo("Nenhum título localizado com os filtros selecionados.", "Atenção")
    EndIf

    nTotsBor := Transform(nVlr, "@E 999,999,999.99")
    nQtdsBor := LEN(qtdBor)

Return

// Processa a exclusï¿½o dos tï¿½tulos marcados na ï¿½rea de trabalho "ITBR" e encerra a tela.
Static Function CAFINEX(oDlg)
    ITBR->(DbGotop())
    While !ITBR->(EOF())
        If !Empty(ITBR->OK)
            //E2_FILIAL+E2_PREFIXO+E2_TIPO+E2_FORNECE+E2_LOJA
            Atuali(ITBR->NBORDERO, ITBR->NTITULO, ITBR->PARCELA, ITBR->PREFIXO, ITBR->TIPO, ITBR->CODFORNEC, ITBR->LOJA)  //  Passando tambï¿½m a parcela
        Endif
        ITBR->(DBSKIP())
    Enddo
    oMark:oBrowse:Refresh()
    oDlg:End()
Return

//-------------------------------------------------------------------
/*/{Protheus.doc} Atuali
Executa a exclusão lógica de um título associado a um borderô, atualizando
as tabelas SE2 e SEA.

@type Static Function
@author João Victor Guimarães / Rodrigo Salomão
@since 07/08/2025
@param _NBORDERO, Character, Número do borderô.
@param _NTITULO, Character, Número do título.
@param _PARCELA, Character, Parcela do título.
@param _PREFIXO, Character, Prefixo do título.
@param _TIPO, Character, Tipo do título.
@param _CODFORNEC, Character, Código do fornecedor.
@param _LOJA, Character, Loja do fornecedor.
@return lRet, Logical, .T. se sucesso, .F. se erro.
/*/
//-------------------------------------------------------------------
//-------------------------------------------------------------------
/*/{Protheus.doc} Atuali (CAFINA04)
Remove um título específico do Borderô.
OTIMIZADA: Usa DbSeek direto na chave única (Index 1) em vez de SQL.
/*/
//-------------------------------------------------------------------
Static Function Atuali(_NBORDERO, _NTITULO, _PARCELA, _PREFIXO, _TIPO, _CODFORNEC, _LOJA)
    Local lRet      := .T.
    
    // Variáveis para o Log
    Local cNF       := ""
    Local cSer      := ""
    Local cCodForn  := ""
    Local cLoja     := ""
    Local cTipo     := ""
    Local cNome     := ""
    Local nValor    := 0
    Local cNumBor   := ""
    Local dDataPgb  := CtoD("")
    
    // Variáveis auxiliares de chave
    Local cChaveSE2 := ""
    Local cChaveSEA := ""
    Local cChaveP01 := ""

    Begin Transaction

        // ----------------------------------------------------------------------
        // 1. BUSCA O TÍTULO NA SE2 (Usando Índice 1: Chave Única)
        // ----------------------------------------------------------------------
        // Índice 1: E2_FILIAL + E2_PREFIXO + E2_NUM + E2_PARCELA + E2_TIPO
        
        DbSelectArea("SE2")
        SE2->(DbSetOrder(1)) 
        
        cChaveSE2 := xFilial("SE2") + _PREFIXO + _NTITULO + _PARCELA + _TIPO


        If SE2->(DbSeek(cChaveSE2))

            //MsgAlert('1-Título encontrado')
            
            // Valida se o título encontrado realmente pertence a este Borderô, Fornecedor e Loja
            // Isso substitui os WHERE da query antiga
            If  SE2->E2_NUMBOR == _NBORDERO   .And. ;
                SE2->E2_FORNECE == _CODFORNEC .And. ;
                SE2->E2_LOJA    == _LOJA      

                //MsgAlert('2-Achou o título, Processar...')

                // Preenche dados para o Log
                cNF      := SE2->E2_NUM
                cSer     := SE2->E2_PREFIXO
                cCodForn := SE2->E2_FORNECE
                cLoja    := SE2->E2_LOJA
                cTipo    := SE2->E2_TIPO
                cNome    := SE2->E2_NOMFOR
                nValor   := SE2->E2_VALOR
                cNumBor  := SE2->E2_NUMBOR
                
                // ------------------------------------------------------------------
                // 2. BUSCA DATA NA SEA (Necessário para o Log)
                // ------------------------------------------------------------------
                // Índice 1 SEA: EA_FILIAL + EA_NUMBOR + EA_PREFIXO + EA_NUM + EA_PARCELA + EA_TIPO
                DbSelectArea("SEA")
                SEA->(DbSetOrder(1))
                
                cChaveSEA := xFilial("SEA") + _NBORDERO + _PREFIXO + _NTITULO + _PARCELA + _TIPO
                
                If SEA->(DbSeek(cChaveSEA))
                    //MsgAlert('2.1-Achou o bordero, Processar...')
                    dDataPgb := SEA->EA_XDTPAG
                EndIf
                
                // Grava o Log
                If !RegistraExclusaoLog(cNF, cSer, cCodForn, cLoja, cNome, nValor, _PARCELA, cTipo, cNumBor, dDataPgb)
                    MsgInfo("Erro ao registrar log da exclusão do título " + _NTITULO, "Erro")
                    lRet := .F.
                EndIf

                // ------------------------------------------------------------------
                // 3. ATUALIZAÇÃO DA SE2 (Se Log OK)
                // ------------------------------------------------------------------
                If lRet
                    // Volta para SE2 (garantia, embora já estivesse posicionado)
                    DbSelectArea("SE2")
                    
                    If Reclock("SE2", .F.)
                        SE2->E2_NUMBOR  := ""
                        SE2->E2_XBLOCKP := "C"      
                        SE2->E2_DTBORDE := CToD("") 
                        SE2->E2_XAGECAO := CToD("") 
                        
                        SE2->(MsUnlock())
                    EndIf
                EndIf
            
            Else
                //MsgAlert('3-Achou o título, mas não bateu Fornecedor/Loja ou Borderô (Segurança)')
                //MsgAlert(SE2->E2_NUMBOR + " => " + _NBORDERO )
                //MsgAlert(SE2->E2_FORNECE + " => " + _CODFORNEC )
                //MsgAlert(SE2->E2_LOJA    + " => " + _LOJA  )
                
                // Achou o título, mas não bateu Fornecedor/Loja ou Borderô (Segurança)
                lRet := .F. 
            EndIf
        Else
            // Título não encontrado
            //MsgAlert('4-Título não encontrado ->'+cChaveSE2)
            lRet := .F.
        EndIf

        If lRet
            
            // ----------------------------------------------------------------------
            // 4. EXCLUSÃO DA SEA
            // ----------------------------------------------------------------------
            // Já estamos posicionados se passou pelo passo 2, mas por segurança fazemos o Seek
            DbSelectArea("SEA")
            SEA->(DbSetOrder(1)) 
            
            // Busca Exata: Filial + Borderô + Prefixo + Titulo + Parcela + Tipo
            cChaveSEA := xFilial("SEA") + _NBORDERO + _PREFIXO + _NTITULO + _PARCELA + _TIPO
            
            If SEA->(DbSeek(cChaveSEA))
                If Reclock("SEA", .F.)
                    SEA->(DbDelete())
                    SEA->(MsUnlock())
                EndIf
            EndIf

            // ----------------------------------------------------------------------
            // 5. EXCLUSÃO DA P01
            // ----------------------------------------------------------------------
            // Índice 1 P01: P01_FILIAL + P01_NUMBOR + P01_PREFIX + P01_NUM + P01_PARCEL + P01_TIPO + P01_FORNEC + P01_LOJA
            DbSelectArea("P01")
            P01->(DbSetOrder(1)) 
            
            // Monta chave completa para tiro certeiro
            cChaveP01 := xFilial("P01") + _NBORDERO + _PREFIXO + _NTITULO + _PARCELA + _TIPO + _CODFORNEC + _LOJA
            
            If P01->(DbSeek(cChaveP01))
                If Reclock("P01", .F.)
                    P01->(DbDelete())
                    P01->(MsUnlock())
                EndIf
            EndIf
            
        EndIf

    End Transaction

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} RegistraExclusaoLog
Registra em log customizado a exclusão de um título do borderô.

@type Static Function
@author João Victor Guimarães
@since 01/02/2024
@return lRet, Logical, .T. se sucesso.
/*/
//-------------------------------------------------------------------
Static Function RegistraExclusaoLog(cNF, cSer, cCodForn, cLoja, cNome, nValor, cParcela, cTipo, cNumBor, dDataPgb)
    Local oLog
    Local lRet := .T.

    oLog := EVS2_LOG_GENERICO():New()
    If !oLog:AddLog("SE2", 0, "COCKPIT DE PAGAMENTOS", cNF, cSer, cCodForn, cLoja, cNome, nValor, cParcela, cTipo, "EXCLUSAO", "Exclusao de titulo no Cockpit de Pagamentos", cNumBor, dDataPgb)
        lRet := .F.
    EndIf
    FREEOBJ(oLog)

Return lRet


/*
TESTE EM DEBUG DA MUDANÇA CRIATRAB PARA FWTEMPORARYTABLE
*/
/*
User Function DBG_CriaTabelaTemp()

	RpcSetType(2)
	RpcSetEnv("01","2010022001")

    U_CAFINA04({}, date(), "", {})

Return Nil
*/
