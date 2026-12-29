#Include "TOTVS.ch"


/*/{Protheus.doc} FA070CAN

O ponto de entrada FA070CAN sera executado apos gravacao dos dados de cancelamento no SE1 e 
antes de estornar os dados do SE5 e de comissao.

Programa Fonte: FINA070.PRW
@type user function
@author Ronaldo Dantas/Plinio Ribeiro
@since 22/12/2025
@history 12/11/2026; Joni; Chamado 000961 - Gera CP (F0192701): só o cancelamento/exclusão da baixa
         por dação (DAC) exclui o título a pagar, e só o CP daquela dação (histórico "CP"+chave do CP).
         A baixa do saldo (RDS etc.) e as demais baixas não excluem CP. A exclusão vai pela chave
         completa do CP (antes ia só por prefixo+número e apagava o primeiro CP do título).
@history 26/11/2026; Joni; Chamado 001014 - Gera CP (cenário 246): CP da NCC passa a ser excluído (a baixa
         da NCC tem E5_RECPAG "P"); CP certo quando a parcela se repete entre fornecedores (valor da baixa).
@history 30/11/2026; Joni; Chamado 001022 - Gera CP (cenário 246): CP da dação pela chave completa (fornecedor
         e loja gravados no histórico pela Gera CP); exclui só o título da partida, mesmo com valor igual.
@history 22/12/2026; Joni; Chamado 001091 (GAP017, cenário 583) - Canc. Baixa em Massa/Lote CAOA (F0171501): exclui só a NCC
         com Razão Especial A gerada por aquele lote (mesma parcela e histórico "BX LOTE: " + lote); o erro volta para a
         rotina, que desfaz o lote. O cancelamento manual segue como estava.
/*/
User Function FA070CAN()

    Local nRecCP := CPDacao()   // Chamado 000961 - 12/11/2026

    If nRecCP > 0 .And. VerAp(nRecCP)
        If DelAp(nRecCP)
            MsgInfo("Título a pagar gerado pelo contas a receber, também foi excluido!")
        Else
            MsgInfo("Não foi possível realizar a exclusão do título a pagar!")
        EndIf
    EndIf

    If !Empty(SE1->E1_XIDP45)
        EstornaP45(SE1->E1_XIDP45) //Gilvan - Chamado 699 - Dealernet 
    Endif

    // Chamado 001091 - 22/12/2026
    If FwIsInCallStack("U_F0171501")
        EstNCCLote()
    Else
        EstornaNCC()
    EndIf
    ALTSTZI1()

Return

/*/{Protheus.doc} EstornaNCC
    Funcao para excluir a NCC vinculada (Flag 'A') gerada pela integração
    @author Wanderley M Silva
/*/
Static Function EstornaNCC()
    Local aArea    := GetArea()
    Local cQuery   := ""
    Local cAliasNCC := GetNextAlias()
    Local aNCC_Excl := {}
    Local lEncontrou := .F.

    Private lMsErroAuto := .F.

    // Busca na SE1 uma NCC que:
    // 1. Seja do mesmo Cliente/Loja do título atual
    // 2. Tenha o mesmo Número (ou regra de vínculo que usaram)
    // 3. Tenha o campo E1_XCODRAZ = 'A' (Marca da Customização)
    // 4. Esteja com Saldo Cheio (E1_SALDO = E1_VALOR) - para garantir que não foi usada

    cQuery := "SELECT R_E_C_N_O_ AS REC_NCC FROM " + RetSqlName("SE1") + " SE1 "
    cQuery += "WHERE E1_FILIAL = '" + SE1->E1_FILIAL + "' "
    cQuery += "AND E1_CLIENTE = '" + SE1->E1_CLIENTE + "' "
    cQuery += "AND E1_LOJA = '" + SE1->E1_LOJA + "' "
    cQuery += "AND E1_PREFIXO = '" + SE1->E1_PREFIXO + "' "    
    cQuery += "AND E1_NUM = '" + SE1->E1_NUM + "' " 
    cQuery += "AND E1_TIPO = 'NCC' "     
    cQuery += "AND E1_XCODRAZ = 'A' "     
    cQuery += "AND E1_SALDO = E1_VALOR "  // Só exclui se a NCC não foi consumida
    cQuery += "AND D_E_L_E_T_ = ' ' "
    

    cAliasNCC := MPSysOpenQuery(cQuery)

    If (cAliasNCC)->(!EOF())
        SE1->(DbGoTo((cAliasNCC)->REC_NCC))
        lEncontrou := .T.
    EndIf

    (cAliasNCC)->(DbCloseArea())

    If lEncontrou
        // Prepara exclusão via ExecAuto FINA040
        aNCC_Excl := {;
            {"E1_FILIAL" , SE1->E1_FILIAL , Nil},;
            {"E1_PREFIXO", SE1->E1_PREFIXO, Nil},;
            {"E1_NUM"    , SE1->E1_NUM    , Nil},;
            {"E1_PARCELA", SE1->E1_PARCELA, Nil},;
            {"E1_TIPO"   , SE1->E1_TIPO   , Nil};
        }

        // Chama rotina automatica FINA040 com opção 5 (Exclusão)
        // Importante: ExecAuto dentro de Ponto de Entrada pode exigir variáveis privadas
        
        MSExecAuto({|x,y| Fina040(x,y)}, aNCC_Excl, 5)

        If lMsErroAuto
            MostraErro()
        EndIf
    EndIf

    RestArea(aArea)
Return

/*/{Protheus.doc} EstNCCLote
	Chamado 001091 - 22/12/2026: exclui a NCC com Razão Especial A que o lote em cancelamento gerou para o título
	posicionado (PE FINM010). Só a da mesma chave, cliente e loja, com o histórico "BX LOTE: " + lote e saldo integral.
	Lote baixado antes deste chamado: a NCC não tem histórico. Ela é tratada do mesmo jeito quando o cancelamento reabre o
	título por inteiro; se o título continua com outra baixa, a NCC sem histórico é dessa outra baixa e não é mexida.
	Erro ou NCC já usada: grava em _cF715NCC e a F0171501 desfaz o lote inteiro.
@author  Joni
@since   22/12/2026
/*/
Static Function EstNCCLote()
    Local aArea     := FwGetArea()
    Local aAreaSE1  := SE1->(FwGetArea())
    Local cChave    := SE1->(E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA) + PadR("NCC", TamSX3("E1_TIPO")[1])
    Local cCli      := SE1->(E1_CLIENTE+E1_LOJA)
    Local cTitulo   := AllTrim(SE1->E1_PREFIXO) + "/" + AllTrim(SE1->E1_NUM) + " parcela " + AllTrim(SE1->E1_PARCELA)
    Local aNCC      := {}
    Local lAchou    := .F.
    Local lReaberto := SE1->E1_SALDO == SE1->E1_VALOR // o SE1 já está com o saldo devolvido por este cancelamento

    Private lMsErroAuto    := .F.
    Private lMsHelpAuto    := .T.
    Private lAutoErrNoFile := .T.

    If AllTrim(SE1->E1_XCODRAZ) == "F" .And. !(AllTrim(SE1->E1_TIPO) $ "NCC|RA")
        SE1->(DbSetOrder(1)) // E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO
        SE1->(DbSeek(cChave))
        While SE1->(!Eof()) .And. SE1->(E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO) == cChave
            If SE1->(E1_CLIENTE+E1_LOJA) == cCli .And. AllTrim(SE1->E1_XCODRAZ) == "A" .And. ;
               (AllTrim(SE1->E1_HIST) == "BX LOTE: " + _cF715Lot .Or. (lReaberto .And. Empty(SE1->E1_HIST)))
                lAchou := .T.
                Exit
            EndIf
            SE1->(DbSkip())
        EndDo

        If lAchou .And. SE1->E1_SALDO <> SE1->E1_VALOR
            _cF715NCC := "A NCC (Razão Especial A) do título " + cTitulo + " já foi utilizada e não pode ser excluída."
        ElseIf lAchou
            aNCC := { {"E1_FILIAL" , SE1->E1_FILIAL , Nil},;
                      {"E1_PREFIXO", SE1->E1_PREFIXO, Nil},;
                      {"E1_NUM"    , SE1->E1_NUM    , Nil},;
                      {"E1_PARCELA", SE1->E1_PARCELA, Nil},;
                      {"E1_TIPO"   , SE1->E1_TIPO   , Nil},;
                      {"E1_CLIENTE", SE1->E1_CLIENTE, Nil},;
                      {"E1_LOJA"   , SE1->E1_LOJA   , Nil} }
            MSExecAuto({|x,y| Fina040(x,y)}, aNCC, 5)
            If lMsErroAuto
                _cF715NCC := "Erro ao excluir a NCC (Razão Especial A) do título " + cTitulo + ":" + CRLF
                aEval(GetAutoGRLog(), {|x| _cF715NCC += x + CRLF})
            EndIf
        EndIf
    EndIf

    SE1->(FwRestArea(aAreaSE1))
    FwRestArea(aArea)
Return

/*/{Protheus.doc} DelAp
	Funcao para Deletar o titulo a pagar gerado pelo contas a receber
@author  Ronaldo Dantas
@since   18/09/2025
@param   nRecCP ,numerico com o RECNO do titulo a pagar (Chamado 000961 - 12/11/2026)
/*/
Static Function DelAp(nRecCP)

    Local aArea     As Array
    Local aArray    As Array
    Local lRet 		As Logical

    Private lMsErroAuto := .F.

    aArea   := FwGetArea()
    lRet    := .F.

    SE2->(DbGoTo(nRecCP))
    if SE2->(!Eof()) .And. !SE2->(Deleted())

		// Chamado 000961 - 12/11/2026: chave completa do indice 1, para o FINA050 posicionar no CP certo
		aArray  :=  {   { "E2_PREFIXO"  , SE2->E2_PREFIXO   , NIL   },  ;
		                { "E2_NUM"      , SE2->E2_NUM       , NIL   },  ;
		                { "E2_PARCELA"  , SE2->E2_PARCELA   , NIL   },  ;
		                { "E2_TIPO"     , SE2->E2_TIPO      , NIL   },  ;
		                { "E2_FORNECE"  , SE2->E2_FORNECE   , NIL   },  ;
		                { "E2_LOJA"     , SE2->E2_LOJA      , NIL   }   }


        lMsErroAuto := .F.

        MsExecAuto({ |x,y,z| FINA050(x,y,z)}, aArray,, 5)

        If !(lRet := !lMsErroAuto)
            MostraErro()
        EndIf

	EndIf

    FwRestArea(aArea)

Return lRet


/*/{Protheus.doc} VerAp
	Funcao para verificar se o titulo a pagar ainda não sofreu baixa
@author  Ronaldo Dantas
@since   23/09/2025
@param   nRecCP ,numerico com o RECNO do titulo a pagar (Chamado 000961 - 12/11/2026)
/*/
Static Function VerAp(nRecCP)
    Local aArea	    As array
    Local lRet      As logical

	aArea	:= SE2->(FWGetArea())
    lRet    := .F.

    SE2->(DbGoTo(nRecCP))
    if SE2->(!Eof()) .And. SE2->E2_SALDO == SE2->E2_VALOR
        lRet := .T.
    endif

    FWRestArea(aArea)

Return lRet

/*/{Protheus.doc} CPDacao
	Chamado 000961 - 12/11/2026: RECNO do título a pagar gerado pelo Gera CP (F0192701) ligado à
	baixa que está sendo cancelada/excluída. O FINA070 chama o FA070CAN com o SE5 posicionado no
	registro principal da baixa escolhida (fa070can, SE5->(dbGoTo(nRecSE5))). Só a dação do título,
	com histórico "CP"+prefixo+número+parcela+tipo do CP, devolve o CP, e só se o E2_XCR dele for
	este título a receber. Qualquer outra baixa (saldo RDS/RDP, NOR etc.) devolve 0.
	Chamado 001014 - 26/11/2026: (1) não exige mais E5_RECPAG = "R": na NCC (e no RA) a baixa é gravada
	com "P", e o CP da NCC nunca era excluído; (2) motivo DAC ou o do FS_C019271 (o que a Gera CP usa);
	(3) a chave do CP não tem fornecedor e a parcela se repete entre fornecedores (ex.: parcela 41 da
	Russi e da AKAD na mesma NCC): com mais de um CP na chave, fica o de valor igual ao da baixa;
	sem um único, devolve -1 (o FA070CA4 já recusa o cancelamento nesse caso). Mesma regra do
	CPDaBaixa do FA070CA4.
	Chamado 001022 - 30/11/2026: a Gera CP passa a gravar no histórico, depois da chave do CP, o fornecedor
	e a loja (F0192701, HistVinCP). Com eles, o CP é achado pela chave completa do índice 1 (um só título),
	mesmo com dois CPs de fornecedores diferentes com a mesma parcela e o mesmo valor. A regra do valor
	fica só para as baixas gravadas antes, sem fornecedor e loja no histórico.
@author  Joni
@since   12/11/2026
@return  numerico, RECNO do SE2; 0 se não há CP; -1 se ambíguo
/*/
Static Function CPDacao()
    Local aArea	    := SE2->(FWGetArea())
    Local nRec      := 0
    Local nQtd      := 0
    Local nX        := 0
    Local cMotBx    := AllTrim(SE5->E5_MOTBX)
    Local cMotCP    := AllTrim(SuperGetMV("FS_C019271", .F., "DAC"))
    Local cChaveCR  := SE1->(E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO)
    Local nTamCP    := Len(SE2->(E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO))
    Local nTamFL    := Len(SE2->(E2_FORNECE+E2_LOJA))
    Local cChaveCP  := ""
    Local cForLoj   := ""
    Local aCand     := {}

    If SE5->(!Eof()) .And. (cMotBx == "DAC" .Or. cMotBx == cMotCP) .And. Left(SE5->E5_HISTOR, 2) == "CP" .And. ;
       SE5->(E5_PREFIXO+E5_NUMERO+E5_PARCELA+E5_TIPO+E5_CLIFOR+E5_LOJA) == SE1->(E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO+E1_CLIENTE+E1_LOJA)

        cChaveCP := PadR(SubStr(SE5->E5_HISTOR, 3), nTamCP)
        cForLoj  := PadR(SubStr(SE5->E5_HISTOR, 3 + nTamCP, nTamFL), nTamFL)   // Chamado 001022
        SE2->(DbSetOrder(1)) // E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA

        If !Empty(cForLoj)
            // Chamado 001022 - 30/11/2026: baixa gravada com fornecedor e loja = chave completa, um único CP
            If SE2->(DbSeek(SE1->E1_FILIAL + cChaveCP + cForLoj)) .And. SE2->E2_XCR == cChaveCR
                AAdd(aCand, {SE2->(Recno()), SE2->E2_VALOR})
            EndIf
        Else
            // Baixa gravada antes do chamado 001022 (histórico só com a chave do CP)
            SE2->(DbSeek(SE1->E1_FILIAL + cChaveCP))
            While SE2->(!Eof()) .And. SE2->(E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO) == SE1->E1_FILIAL + cChaveCP
                If SE2->E2_XCR == cChaveCR
                    AAdd(aCand, {SE2->(Recno()), SE2->E2_VALOR})
                EndIf
                SE2->(DbSkip())
            EndDo
        EndIf

        If Len(aCand) == 1
            nRec := aCand[1][1]
        ElseIf Len(aCand) > 1
            For nX := 1 To Len(aCand)
                If Round(aCand[nX][2], 2) == Round(SE5->E5_VALOR, 2)
                    nQtd++
                    nRec := aCand[nX][1]
                EndIf
            Next nX
            If nQtd <> 1
                nRec := -1
            EndIf
        EndIf
    EndIf

    FWRestArea(aArea)

Return nRec

/*/{Protheus.doc} ALTSTZI1
    Função para preencher status de titulo em aberto.
    @type  Static Function
    @author Edson Bella - TOTVS
    @since 30/01/2026
    @see (links_or_references)
    /*/
Static Function ALTSTZI1()
Local cQuery := ""
Local cAlias := GetNextAlias()

cQuery := " SELECT "
cQuery += " ZI1.R_E_C_N_O_ AS REC_ZI1 "
cQuery += " FROM " + RetSqlName("ZI1") + " ZI1 "
cQuery += " WHERE ZI1.ZI1_FILIAL = '" + xFilial("ZI1") + "' "
cQuery += " AND ZI1.ZI1_NUMTIT = '" + SE1->E1_IDCNAB + "' "
cQuery += " AND ZI1.D_E_L_E_T_ = '' "

//DbUseArea(.T., "TOPCONN", TcGenQry(,, cQuery), cAlias, .T., .T.)
cAlias	:= MPSysOpenQuery(ChangeQuery(cQuery))

//DBGoTop()
If (cAlias)->REC_ZI1 > 0
    DBSelectArea("ZI1")
    DBGoTo((cAlias)->REC_ZI1)
    RecLock("ZI1")
    ZI1->ZI1_STATUS := "Titulo com cancelamento de baixa"
    MsUnLock()
EndIf

(cAlias)->(DbCloseArea())

Return 

/*/{Protheus.doc} EstornaP45
    Estorna e ajusta status do titulo na P45 - Dealernet
    @type  Static Function
    @author Gilvan Reis
    @since 21/04/2026
    @see (links_or_references)
    /*/
Static Function EstornaP45(_IdP45)

    Local aArea    := GetArea()
    Local cQuery   := ""
    Local cAlias1  := GetNextAlias()
    Local cAlias2  := GetNextAlias()

    cQuery := " SELECT  P45.R_E_C_N_O_ AS RECP45 FROM " + RetSqlName("P45") + " P45 "
    cQuery += " WHERE P45_IDSE1 = '"+_IdP45+"'
    cQuery += " AND D_E_L_E_T_ = ' ' "
    
    cAlias1 := MPSysOpenQuery(cQuery)

    IF (cAlias1)->( !EoF() )

 	    P45->( dbGoTo((cAlias1)->RECP45) )
        
        cIdExt := P45->P45_IDEXTE 

        RecLock("P45", .F.)
            DbDelete()
        P45->(MsUnlock())
        
        cQuery := " SELECT P45.R_E_C_N_O_ AS RECP45 FROM " + RetSqlName("P45") + " P45 " 
        cQuery += " WHERE P45_IDEXTE = '"+cIdExt+"' 
        cQuery += " AND P45_TPLIN IN ('1','2') "             
        cQuery += " AND D_E_L_E_T_ = ' '

        cAlias2 := MPSysOpenQuery(cQuery)

        IF (cAlias2)->( !EoF() )

            P45->( dbGoTo((cAlias2)->RECP45) ) 

            RecLock( "P45"  ,.F. )                 
                P45->P45_LIQUID := "" //Limpo este campo do tit pai para nova liquidacao caso seja baixado novamente
            P45->( msUnLock() )

        EndIf
    
        (cAlias2)->(DbCloseArea())
        
    Endif

    (cAlias1)->(DbCloseArea())

    RestArea(aArea)
    
Return
