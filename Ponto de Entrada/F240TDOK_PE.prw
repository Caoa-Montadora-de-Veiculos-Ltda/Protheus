#INCLUDE 'TOTVS.CH'
#INCLUDE 'Topconn.CH'
#include "fileio.ch"

/*
    - ETAPA 2
    - PONTO DE ENTRADA PARA VALIDAÇÃO DOS TITULOS SELECIONADOS PARA GERAR BORDEOR
    - VERIFICAR SE O FORNECEDOR ESTA COM FORMA DE PAGAMENTO PREECHIDO
    - VERIFICAR AMARRACAO DO TIPO/FORMA DE PAGAMENTO NAS TABELAS DE AMARRAÇÃO
    - TUDO OK SEGUI COM O RETORNO = .T.
    DOCUMENTACAO: https://tdn.totvs.com/pages/releaseview.action?pageId=641439209
*/

User Function F240TDOK()
    
    //Local cMarca        := Paramixb[1] //marca usada no título selecionado
    //Local cSE2Alias     := Paramixb[2] //tabela temporária com os títulos da tela
    //Local cQryZF1
    //Local cZF1Alias 
    //Local cTipoBor      := GetMV("MV_ZTIPBOR")
    //Local cTxtLog       := ""
    Local lRetorno      := .T.

    //VALIDACAO TIPO BORDERO (A = AUTOMATICO | M = MANUAL)
    // Bloco desativado pelo chamado 000457 - onde sera definido automaticamentre as modalidades, entao nao precisara mais dessa validação
    // Estudar remoção deste PE do RPO.
    
    /*    
    IF cTipoBor = "A"

        If !Empty( cMarca )
        
            //POSICIONA NO PRIMEIRO ITEM DA LISTA
            (cSE2Alias)->(dbGoTop())
            
            WHILE (cSE2Alias)->(!EoF())

                //VALIDA SE O REGISTRO FOI MARCADO CORRETAMENTE
                If (cSE2Alias)->E2_OK == cMarca

                    //PRIMEIRA VALIDACAO - FORNECEDOR POSSUI A2_FORMPAG PREECHIDO;
                    DbSelectArea('SA2')
                    SA2->(dbGoTop())
                    SA2->(DbSetOrder(1))
                    
                    If SA2->(DbSeek(xfilial("SA2")+(cSE2Alias)->E2_FORNECE+(cSE2Alias)->E2_LOJA))
                        
                        //VALIDACAO DO FORNECEDOR
                        IF EMPTY(ALLTRIM(SA2->A2_FORMPAG))
                            
                            cTxtLog  += "Fornecedor (" + (cSE2Alias)->E2_FORNECE + " | " + (cSE2Alias)->E2_LOJA  + " | " +  Alltrim((cSE2Alias)->E2_NOMFOR) + ") Nao possui forma de pagamento cadastrado." + CRLF + CRLF
                            //MsgInfo("Fornecedor nao possui forma de pagamento cadastrado.","Bordero de Pagamentos.")
                            //lRetorno := .F.
                            //Exit
                        
                        //VALIDACAO DA AMARRACAO DA TABELA PERSONALIZADA ZF1
                        ELSE
                            
                            cZF1Alias := GetNextAlias()
                            
                            cQryZF1 := " SELECT "
                            cQryZF1 += " ZF1.R_E_C_N_O_ AS RECZF1 "
                            cQryZF1 += " FROM " + RetSqlName("ZF1")+ " ZF1 "
                            cQryZF1 += " WHERE 1=1 "
                            cQryZF1 += " AND ZF1.D_E_L_E_T_ = ' ' "
                            cQryZF1 += " AND ZF1.ZF1_FORMPG = '" + ALLTRIM(SA2->A2_FORMPAG) + "' "

                            TCQUERY cQryZF1 NEW ALIAS (cZF1Alias)

                            IF (cZF1Alias)->RECZF1 = 0

                                cTxtLog  += "Forma de Pagamento (" + ALLTRIM(SA2->A2_FORMPAG) + " - " + ALLTRIM(POSICIONE("SX5",1,XFILIAL("SX5")+"58"+ALLTRIM(SA2->A2_FORMPAG),"X5_DESCRI")) + ") Nao possui Amarracao Inteligente. (Tabela ZF1)." + CRLF + CRLF
                            
                            EndIF
                            
                            (cZF1Alias)->(DbCloseArea())

                        
                        ENDIF

                    EndIF

                    SA2->(DbCloseArea())
                
                ENDIF

                (cSE2Alias)->(DbSkip())

            EndDo
            
        ENDIF

        IF !Empty(Alltrim(cTxtLog))
            
            IF MsgYesNo("Bordero nao poderá ser gerado." + CRLF + CRLF + "Deseja Visualizar o Log?", "Bordero de Pagamentos.")
                fGeraLog(cTxtLog)
            Endif
            
            lRetorno := .F.

        Endif


    ELSE

        //MsgAlert("Bordero Manual sem validacoes.")
        lRetorno := .T.

    ENDIF
    */

Return lRetorno


Static Function fGeraLog(cTxtLog)

    Local cCaminho
    Local cArquivo

    // Pega o caminho que ira cirar o arquivio
    cCaminho := fPegaDir() 

    // Cria o arquivo
    cArquivo := FCREATE(cCaminho + "\log_bordero_" + dToS(Date()) + "_" + StrTran(Time(), ':', '-') + ".txt")

    // Abre o arquivo
    nHandle := fopen(cCaminho + "\log_bordero_" + dToS(Date()) + "_" + StrTran(Time(), ':', '-') + ".txt" , FO_READWRITE + FO_SHARED )
    
    If cArquivo == -1

        MsgStop('Erro de abertura : FERROR '+str(ferror(),4))

    Else

        FSeek(cArquivo, 0, FS_END)  // Posiciona no fim do arquivo
        FWrite(cArquivo, cTxtLog)   // Insere texto no arquivo
        fclose(cArquivo)            // Fecha arquivo

    Endif

Return


Static Function fPegaDir()

	Local cPasta := ""  
    Local cDirIni := GetTempPath()
    Local cTipArq := ""
    Local cTitulo := "Selecione a Pasta para Salvar o LOG"
    Local lSalvar := .F.
	
 
	/* ---------------------------- DIRETORIO SALVAR ---------------------------- */

    //Se não estiver sendo executado via job
    If ! IsBlind()
 
        //Chama a função para buscar arquivos
        cPasta := tFileDialog(;
            cTipArq,;                  // Filtragem de tipos de arquivos que serão selecionados
            cTitulo,;                  // Título da Janela para seleção dos arquivos
            ,;                         // Compatibilidade
            cDirIni,;                  // Diretório inicial da busca de arquivos
            lSalvar,;                  // Se for .T., será uma Save Dialog, senão será Open Dialog
            GETF_RETDIRECTORY;         // Se não passar parâmetro, irá pegar apenas 1 arquivo; Se for informado GETF_MULTISELECT será possível pegar mais de 1 arquivo; Se for informado GETF_RETDIRECTORY será possível selecionar o diretório
        )
 
    EndIf 

Return(cPasta)

