#INCLUDE "TOTVS.CH"
#INCLUDE "FWMVCDEF.CH"

#define F16_PARENT  "FS_C012195"   // pasta de entrada dos .csv (servidor)
#define F16_PAROK   "FS_C012196"   // pasta dos arquivos processados sem inconsistência
#define F16_PARERR  "FS_C012197"   // pasta dos arquivos com inconsistência
#define F16_SEP     ";"
#define F16_ACAO    2              // Garantia (índice do F0121911 "ACOES")
#define F16_TITULO  "Importação de Garantias (CSV)"

/*/{Protheus.doc} F0121916
    EIC09-ID01219 (MIT041 - Claim, Garantia e Reembolso) - chamado 001015.
    Importação de Garantias por arquivo .csv, em Outras Ações > Importar CSV
    do Claim, Garantia e Reembolso (F0121910).

    Lê todos os .csv da pasta do parâmetro FS_C012195 (servidor). Cada linha
    do arquivo é uma Garantia, incluída pelo modelo MVC da F0121910 em modo
    automático (FWLoadModel + SetValue + VldData + CommitData): passam todas
    as validações, gatilhos e a gravação da tela (título no Financeiro, P56 e
    rastro P55, numa transação por linha).

    Arquivo: separador ";", primeira linha com os nomes dos campos da P56
    (ordem livre), datas dd-mm-aaaa ou dd/mm/aaaa, valor com vírgula decimal,
    texto em UTF-8 ou Windows-1252. Linha em branco é ignorada.

    Para cada arquivo grava o log <AAAAMMDD_HHMMSS>_<nome>.log com o resultado
    de cada linha e as métricas (início, fim, tempo total, total de linhas,
    sucesso, falha). Todas as linhas com sucesso: o .csv vai para a pasta do
    FS_C012196; alguma inconsistência: vai para a pasta do FS_C012197. O log
    vai para a mesma pasta do .csv.

    Chamado 001080 (18/12/2026): pela tela, a seleção abre na pasta do
    FS_C012195 e o resultado vai para as pastas do FS_C012196 (sucesso) e do
    FS_C012197 (falha), no servidor ou na máquina/rede; parâmetro vazio = as
    subpastas abaixo. No fim, o usuário pode gravar uma cópia do log.

    Chamado 001084 (retorno de 20/12/2026): com a pasta selecionada fora do
    servidor (máquina ou rede do usuário), os .csv NÃO saem de lá: vai uma
    cópia para a pasta de sucesso ou de falha (parâmetros acima) e o original
    fica na pasta do usuário. O log fica sempre numa pasta do servidor (a do
    parâmetro; com destino local, a pasta de trabalho do servidor) e, com
    destino local, também ao lado da cópia do .csv.

    Chamado 001089 (21/12/2026): com a pasta selecionada fora do servidor, o
    log é gravado automaticamente também nessa pasta (sem a pergunta da cópia
    do log, que fica só para a pasta escolhida no servidor) e o .csv
    processado tem a extensão trocada para .prc, para não ser importado de
    novo; a mensagem final informa a troca.

    Chamado 001061 (10/12/2026): sem Schedule. Pela tela o usuário seleciona a
    pasta onde estão os .csv (na máquina dele ou no servidor); os arquivos vão
    para as subpastas "processados" e "inconsistencias" da pasta selecionada,
    com o log. Pasta local: os .csv são copiados para uma pasta de trabalho no
    servidor, processados lá e devolvidos (com o log) às subpastas locais.
    Colunas novas: P56_VLCRUZ (valor em R$; a taxa P56_E1TXIN é calculada =
    valor em R$ / valor na moeda), P56_E1TXIN (taxa, quando vier sem o valor em
    R$), P56_CCUSTO (centro de custo), P56_CONTAB (conta contábil) e P56_CLVL
    (centro de lucro = classe de valor), estes três quando existirem na P56.
    Cada linha é gravada na filial do P56_FILIAL (vazio = filial logada).

@type       User Function
@author     Joni
@since      26/11/2026
@version    12.1.2510
@param      xPar, variant, parâmetros do Schedule (array {empresa, filial, ...}) ou Nil
@param      cPasEnt, character, pasta de entrada (vazio = FS_C012195; uso em teste)
@param      cPasOk, character, pasta dos processados (vazio = FS_C012196; uso em teste)
@param      cPasErr, character, pasta das inconsistências (vazio = FS_C012197; uso em teste)
@return     array, um item por arquivo {arquivo, total, sucesso, falha, pasta destino, log, mensagem}
@history    26/11/2026; Joni; Criação (chamado 001015): no lugar da carga em lote antiga do EIC09.
@history    10/12/2026; Joni; Chamado 001061: sem Schedule, seleção da pasta; taxa pelo valor em R$; CC, conta e centro de lucro.
@history    18/12/2026; Joni; Chamado 001080: seleção posicionada no FS_C012195; resultado nas pastas do FS_C012196/FS_C012197; cópia do log no fim.
@history    20/12/2026; Joni; Chamado 001084: pasta selecionada local -> cópia do .csv (original fica com o usuário); log sempre no servidor.
@history    21/12/2026; Joni; Chamado 001089: pasta selecionada local -> log gravado nela sem pergunta; original .csv -> .prc; nova mensagem final.
/*/
User Function F0121916(xPar, cPasEnt, cPasOk, cPasErr)
    Local aRet      := {}
    Local aArqs     := {}
    Local cMsg      := ""
    Local lJob      := IsBlind()
    Local lLocal    := Type("lF16Loc") == "L" .And. lF16Loc    //chamada pela F16Tela com a pasta da máquina do usuário
    Local lTela     := Type("cF16Ok") == "C" .And. !Empty(cF16Ok) //chamado 001080: chamada pela F16Tela (pastas finais em cF16Ok/cF16Err)

    //Chamado 001061: pelo menu da F0121910 o browse passa alias, recno e opção: não são pastas
    If ValType(cPasEnt) <> "C"
        cPasEnt     := ""
        cPasOk      := ""
        cPasErr     := ""
    EndIf

    Default cPasEnt := ""
    Default cPasOk  := ""
    Default cPasErr := ""

    //Chamado 001061: pela tela, o usuário seleciona a pasta dos .csv (não há mais Schedule)
    If !lJob .And. Empty(cPasEnt)
        Return F16Tela()
    EndIf

    If Empty(cPasEnt)
        cPasEnt     := SuperGetMV(F16_PARENT, .F., "")
    EndIf
    If Empty(cPasOk)
        cPasOk      := SuperGetMV(F16_PAROK, .F., "")
    EndIf
    If Empty(cPasErr)
        cPasErr     := SuperGetMV(F16_PARERR, .F., "")
    EndIf
    cPasEnt         := F16Barra(cPasEnt)
    cPasOk          := F16Barra(cPasOk)
    cPasErr         := F16Barra(cPasErr)

    cMsg            := F16Prepara(cPasEnt, cPasOk, cPasErr)

    If Empty(cMsg) .And. !LockByName("F0121916" + cEmpAnt, .T., .F.)
        cMsg        := "A importação de Garantias já está em execução nesta empresa. Tente de novo em instantes."
    EndIf

    If Empty(cMsg)
        aArqs       := F16Lista(cPasEnt)
        If Len(aArqs) == 0
            F16Aviso(lJob, "Nenhum arquivo .csv na pasta " + cPasEnt + ".", .F.)
        ElseIf lJob
            aRet    := F16Proc(aArqs, cPasEnt, cPasOk, cPasErr, lJob)
        ElseIf MsgYesNo("Processar " + cValToChar(Len(aArqs)) + " arquivo(s) .csv da pasta " + IIf(lLocal, cF16Sel, cPasEnt) + "?" + CRLF + CRLF + ;
                "Sem inconsistência: " + IIf(lTela, cF16Ok, cPasOk) + CRLF + ;
                "Com inconsistência: " + IIf(lTela, cF16Err, cPasErr), F16_TITULO)
            Processa({|| aRet := F16Proc(aArqs, cPasEnt, cPasOk, cPasErr, lJob)}, F16_TITULO, "Processando...", .F.)
            If !lTela      //pela tela o resumo sai depois da devolução (F16Tela)
                F16Resumo(aRet)
            EndIf
        EndIf
        UnLockByName("F0121916" + cEmpAnt, .T., .F.)
    Else
        F16Aviso(lJob, cMsg, .T.)
    EndIf

Return aRet

/*/{Protheus.doc} F16Tela
    Chamado 001061: seleção da pasta dos .csv (local ou no servidor). Pasta
    local: copia os .csv para uma pasta de trabalho no servidor, processa e
    devolve o .csv e o log para a pasta de destino local.
    Chamado 001080: a seleção abre posicionada na pasta do FS_C012195; o
    resultado vai para as pastas dos parâmetros FS_C012196 (sucesso) e
    FS_C012197 (falha), no servidor ou na máquina/rede do usuário. Parâmetro
    vazio: subpastas "processados" e "inconsistencias" da pasta selecionada
    (como no 001061). No fim, oferece copiar o(s) log(s) para outra pasta.
@type   Static Function
@author Joni
@since  10/12/2026
@return array, resultado por arquivo (como a U_F0121916)
/*/
Static Function F16Tela()
    Local aRet      := {}
    Local aDir      := {}
    Local cIni      := F16Barra(SuperGetMV(F16_PARENT, .F., ""))
    Local cParOk    := F16Barra(SuperGetMV(F16_PAROK, .F., ""))
    Local cParErr   := F16Barra(SuperGetMV(F16_PARERR, .F., ""))
    Local cSel      := ""
    Local cSrv      := ""
    Local cBase     := ""       //pasta do servidor em que os .csv são processados
    Local cOkSrv    := ""       //destino no servidor dos processados (final ou de passagem)
    Local cErrSrv   := ""
    Local cAviso    := ""
    Local aFalha    := {}       //.csv que não chegaram ao servidor
    Local lLocal    := .F.
    Local lOkLoc    := .F.
    Local lErrLoc   := .F.
    Local lTudo     := .T.
    Local lDevolve  := .F.
    Local lFalha    := .F.      //chamado 001089: alguma ocorrência no fechamento do arquivo
    Local nFlags    := GETF_RETDIRECTORY + GETF_LOCALHARD + GETF_NETWORKDRIVE
    Local nI        := 0

    Private lF16Loc := .F.
    Private cF16Sel := ""       //pasta local escolhida, para a mensagem da U_F0121916
    Private cF16Ok  := ""       //chamado 001080: pasta final dos processados (o que o usuário vê)
    Private cF16Err := ""       //chamado 001080: pasta final das inconsistências

    //Chamado 001084: a janela sempre oferece o servidor, as unidades locais e a rede (antes, com pasta do servidor
    //no parâmetro, abria só o servidor e o usuário não alcançava as pastas locais); a pasta inicial segue o parâmetro
    cSel           := cGetFile("Arquivos CSV (*.csv)|*.csv", "Selecione a pasta dos arquivos .csv de Garantia", 0, cIni, .T., nFlags, .T.)
    If Empty(cSel)
        Return aRet
    EndIf
    cSel            := F16Barra(cSel)
    lLocal          := F16Local(cSel)

    //Chamado 001080: destinos pelos parâmetros; vazio = subpastas da pasta selecionada
    cF16Ok          := IIf(Empty(cParOk), cSel + "processados\", cParOk)
    cF16Err         := IIf(Empty(cParErr), cSel + "inconsistencias\", cParErr)
    If Upper(cF16Ok) == Upper(cSel) .Or. Upper(cF16Err) == Upper(cSel)
        FWAlertError("A pasta selecionada (" + cSel + ") não pode ser a mesma dos processados (" + F16_PAROK + ") ou das inconsistências (" + ;
            F16_PARERR + "). Nenhum arquivo foi importado.", F16_TITULO)
        Return aRet
    EndIf
    lOkLoc          := F16Local(cF16Ok)
    lErrLoc         := F16Local(cF16Err)
    For nI := 1 To 2
        If IIf(nI == 1, lOkLoc, lErrLoc) .And. !ExistDir(IIf(nI == 1, cF16Ok, cF16Err)) .And. MakeDir(IIf(nI == 1, cF16Ok, cF16Err)) <> 0
            FWAlertError("Não foi possível criar a pasta " + IIf(nI == 1, cF16Ok, cF16Err) + ". Nenhum arquivo foi importado.", F16_TITULO)
            Return aRet
        EndIf
    Next nI

    If lLocal
        //Pasta local: copia os .csv para a pasta de trabalho no servidor
        aDir        := Directory(cSel + "*.csv")
        If Len(aDir) == 0
            FWAlertInfo("Nenhum arquivo .csv na pasta " + cSel + ".", F16_TITULO)
            Return aRet
        EndIf
        cSrv        := "\f0121916\" + AllTrim(cEmpAnt) + "_" + AllTrim(RetCodUsr()) + "_" + DToS(Date()) + StrTran(Time(), ":", "") + "\"
        If !FWMakeDir(cSrv, .F.) .And. !ExistDir(cSrv)
            FWAlertError("Não foi possível criar a pasta de trabalho " + cSrv + " no servidor. Nenhum arquivo foi importado.", F16_TITULO)
            Return aRet
        EndIf
        For nI := 1 To Len(aDir)
            If !CpyT2S(cSel + aDir[nI][1], cSrv, .F., .F.)
                FErase(cSrv + aDir[nI][1])      //cópia incompleta não pode ser importada
                aAdd(aFalha, aDir[nI][1])
            EndIf
        Next nI
        If Len(aFalha) > 0
            FWAlertError("Arquivo(s) que não puderam ser copiados para o servidor e NÃO serão importados agora: " + F16Junta(aFalha) + ;
                ". Eles continuam em " + cSel + ".", F16_TITULO)
            If Len(aFalha) == Len(aDir)
                F16Limpa(cSrv, .T.)
                Return aRet
            EndIf
        EndIf
        lF16Loc     := .T.
        cF16Sel     := cSel
        cBase       := cSrv
    Else
        cBase       := cSel
    EndIf

    //Destino local: processa para uma subpasta de passagem no servidor e depois devolve
    cOkSrv          := IIf(lOkLoc, cBase + "processados\", cF16Ok)
    cErrSrv         := IIf(lErrLoc, cBase + "inconsistencias\", cF16Err)
    aRet            := U_F0121916(Nil, cBase, cOkSrv, cErrSrv)

    //Nada processado (resposta "Não", importação em uso...): apaga a cópia do servidor
    If Len(aRet) == 0
        If lLocal
            F16Limpa(cSrv, .T.)
        EndIf
        Return aRet
    EndIf

    For nI := 1 To Len(aRet)
        lFalha      := .F.
        lDevolve    := IIf(aRet[nI][5] == cOkSrv, lOkLoc, lErrLoc)
        //Chamado 001089: pasta escolhida local = o original processado vira .prc (antes da devolução, para a
        //linha do log já ir nas cópias do log)
        If lLocal .And. !F16Prc(aRet[nI], cSel)
            lFalha  := .T.
        EndIf
        If lDevolve
            //Destino local: devolve o .csv e o log. Chamado 001084: pasta escolhida local = o original fica e o log
            //continua também no servidor (pasta de trabalho)
            If !F16Devolve(aRet[nI], IIf(aRet[nI][5] == cOkSrv, cF16Ok, cF16Err), IIf(lLocal, cSel, ""), lLocal)
                lTudo   := .F.
                lFalha  := .T.
            EndIf
        ElseIf lLocal
            //Destino no servidor com a pasta escolhida local: a cópia do .csv e o log já estão no destino;
            //chamado 001084: o original local fica na pasta do usuário
            If !F16Fecha(aRet[nI], cSel)
                lTudo   := .F.
                lFalha  := .T.
            EndIf
        EndIf
        //Chamado 001089: pasta escolhida local = o log vai, sem pergunta, para a pasta escolhida (depois do
        //F16Devolve/F16Fecha, que ainda acrescentam ocorrências ao log)
        If lLocal .And. !F16LogOri(aRet[nI], cSel)
            lFalha  := .T.
        EndIf
        If lFalha .And. aRet[nI][3] > 0
            cAviso  += aRet[nI][1] + ": " + aRet[nI][7] + CRLF + CRLF
        EndIf
    Next nI
    If lLocal .And. lTudo
        F16Limpa(cSrv, .F.)
    ElseIf !lLocal
        F16Limpa2(cBase)
    EndIf
    If !Empty(cAviso)
        FWAlertError(cAviso, F16_TITULO)
    EndIf
    F16Resumo(aRet)
    //Chamado 001089: com a pasta escolhida local o log já foi gravado nela; a pergunta da cópia fica só para a
    //pasta escolhida no servidor
    If !lLocal
        F16CpLog(aRet)
    EndIf

Return aRet

/*/{Protheus.doc} F16Local
    Chamado 001080: .T. = pasta da máquina do usuário ou da rede (C:\..., \\srv\...);
    .F. = pasta do servidor (\...).
@type   Static Function
@author Joni
@since  18/12/2026
@param  cPasta, character, pasta
@return logical
/*/
Static Function F16Local(cPasta)
Return SubStr(cPasta, 2, 1) == ":" .Or. Left(cPasta, 2) == "\\"

/*/{Protheus.doc} F16Limpa2
    Chamado 001080: pasta escolhida no servidor com destino local: apaga as
    subpastas de passagem se ficaram vazias (DirRemove não apaga pasta com arquivo).
@type   Static Function
@author Joni
@since  18/12/2026
@return nil
/*/
Static Function F16Limpa2(cBase)
    If ExistDir(cBase + "processados\") .And. Len(Directory(cBase + "processados\*.*")) == 0
        DirRemove(cBase + "processados\")
    EndIf
    If ExistDir(cBase + "inconsistencias\") .And. Len(Directory(cBase + "inconsistencias\*.*")) == 0
        DirRemove(cBase + "inconsistencias\")
    EndIf
Return Nil

/*/{Protheus.doc} F16Fecha
    Chamado 001080: pasta escolhida local e destino no servidor (parâmetro):
    a cópia do .csv já foi movida da pasta de trabalho para o destino. Se não
    foi, avisa onde ficou.
    Chamado 001084 (20/12/2026): o original local não é mais apagado (fica na
    pasta do usuário); o log fica no destino do servidor.
@type   Static Function
@author Joni
@since  18/12/2026
@param  aArq, array, resultado do arquivo (F16Arq), atualizado aqui
@param  cSel, character, pasta local escolhida
@return logical, .T. = cópia no destino
/*/
Static Function F16Fecha(aArq, cSel)
    Local cMsg      := ""
    Local lOk       := .T.

    If !(aArq[8] == aArq[5])
        lOk         := .F.
        cMsg        := "Não foi possível copiar o arquivo para " + aArq[5] + ". O original continua em " + cSel + ;
                       " e há uma cópia no servidor em " + aArq[8] + ". " + F16Nao(aArq[3])
    EndIf
    If !lOk
        F16LogMais(aArq[9] + aArq[6], "Atenção            - " + cMsg)
        aArq[7]     := cMsg + IIf(Empty(aArq[7]), "", " " + aArq[7])
    EndIf

Return lOk

/*/{Protheus.doc} F16Prc
    Chamado 001089 (21/12/2026): pasta escolhida local. O .csv processado,
    que fica na pasta escolhida, é renomeado para .prc (mesmo nome; se já
    houver um .prc com ele, ganha data e hora), para não ser importado de
    novo e duplicar as Garantias. Registra no log. O nome do .prc vai no 11º
    item do resultado (vazio = não renomeado).
@type   Static Function
@author Joni
@since  21/12/2026
@param  aArq, array, resultado do arquivo (F16Arq), atualizado aqui
@param  cSel, character, pasta local escolhida
@return logical, .T. = renomeado
/*/
Static Function F16Prc(aArq, cSel)
    Local cPrc      := Left(aArq[1], RAt(".", aArq[1]) - 1) + ".prc"
    Local cMsg      := ""
    Local lOk       := .F.

    Do While Len(aArq) < 12     //10º: cópia do log no destino local; 11º: .prc; 12º: log na pasta escolhida
        aAdd(aArq, "")
    EndDo

    cPrc            := F16Nome(cSel, cPrc)
    lOk             := File(cSel + aArq[1]) .And. FRename(cSel + aArq[1], cSel + cPrc) >= 0 .And. File(cSel + cPrc)
    If lOk
        aArq[11]    := cPrc
        F16LogMais(aArq[9] + aArq[6], "Original renomeado - " + cSel + cPrc + " (extensão .prc, para não ser importado de novo)")
    Else
        cMsg        := "Não foi possível alterar a extensão de " + aArq[1] + " para .prc em " + cSel + ": o arquivo continua como .csv. " + F16Nao(aArq[3])
        F16LogMais(aArq[9] + aArq[6], "Atenção            - " + cMsg)
        aArq[7]     := cMsg + IIf(Empty(aArq[7]), "", " " + aArq[7])
    EndIf

Return lOk

/*/{Protheus.doc} F16LogOri
    Chamado 001089 (21/12/2026): pasta escolhida local. Grava, sem perguntar,
    uma cópia do log na própria pasta escolhida (origem do processamento),
    sem sobrescrever (nome repetido ganha data e hora). O log continua no
    servidor; o caminho da cópia vai no 12º item do resultado.
@type   Static Function
@author Joni
@since  21/12/2026
@param  aArq, array, resultado do arquivo (F16Arq, já com 12 itens pela F16Prc), atualizado aqui
@param  cSel, character, pasta local escolhida
@return logical, .T. = log gravado na pasta escolhida
/*/
Static Function F16LogOri(aArq, cSel)
    Local cNovo     := ""
    Local cMsg      := ""
    Local lOk       := .F.

    lOk             := F16Copia(aArq[9], aArq[6], cSel, @cNovo)
    //A F16Copia troca o nome no servidor quando o nome já existe na pasta escolhida
    If !Empty(cNovo) .And. !(cNovo == aArq[6]) .And. File(aArq[9] + cNovo)
        aArq[6]     := cNovo
    EndIf
    If lOk
        aArq[12]    := cSel + cNovo
    Else
        cMsg        := "O log não pôde ser gravado em " + cSel + " e ficou no servidor em " + aArq[9] + "."
        aArq[7]     := cMsg + IIf(Empty(aArq[7]), "", " " + aArq[7])
    EndIf

Return lOk

/*/{Protheus.doc} F16CpLog
    Chamado 001080: no fim do processamento pela tela, pergunta se o usuário
    quer uma cópia do(s) log(s) em outra pasta (local, rede ou servidor) e
    copia, sem sobrescrever (nome repetido ganha data e hora). Avisa o que
    foi copiado e o que não foi.
@type   Static Function
@author Joni
@since  18/12/2026
@param  aRes, array, resultado por arquivo (F16Arq)
@return nil
/*/
Static Function F16CpLog(aRes)
    Local aOk       := {}
    Local aErr      := {}
    Local cDst      := ""
    Local cTmp      := ""
    Local cNovo     := ""
    Local cOrig     := ""
    Local cIni      := F16Barra(SuperGetMV(F16_PARENT, .F., ""))
    Local lOk       := .F.
    Local nFlags    := GETF_RETDIRECTORY + GETF_LOCALHARD + GETF_NETWORKDRIVE
    Local nI        := 0

    If Len(aRes) == 0 .Or. !MsgYesNo("Deseja gravar uma cópia do(s) log(s) do processamento em outra pasta?", F16_TITULO)
        Return Nil
    EndIf
    //Chamado 001080: a janela abre na pasta do parâmetro de processamento, como na seleção dos .csv;
    //a raiz do servidor não é aceita como destino
    //Chamado 001084: servidor, unidades locais e rede sempre disponíveis (nFlags fixo), também com pasta do servidor no parâmetro
    Do While .T.
        cDst        := cGetFile("Todos os arquivos (*.*)|*.*", "Selecione a pasta para a cópia do(s) log(s)", 0, cIni, .T., nFlags, .T.)
        If Empty(cDst)
            FWAlertInfo("Nenhuma pasta selecionada: a cópia do log não foi feita.", F16_TITULO)
            Return Nil
        EndIf
        cDst        := F16Barra(cDst)
        If Empty(StrTran(cDst, "\", ""))    //"\" ou "\\": raiz, sem nome de pasta
            FWAlertInfo("A raiz do servidor não pode receber a cópia do log. Escolha uma pasta.", F16_TITULO)
            Loop
        EndIf
        Exit
    EndDo

    //Passagem pelo servidor: o log (local ou do servidor) vai para uma pasta temporária e de lá para o destino
    cTmp            := "\f0121916\log_" + AllTrim(RetCodUsr()) + "_" + DToS(Date()) + StrTran(Time(), ":", "") + "\"
    If !FWMakeDir(cTmp, .F.) .And. !ExistDir(cTmp)
        FWAlertError("Não foi possível criar a pasta temporária " + cTmp + " no servidor. A cópia do log não foi feita.", F16_TITULO)
        Return Nil
    EndIf

    For nI := 1 To Len(aRes)
        cOrig       := aRes[nI][9] + aRes[nI][6]
        cNovo       := F16Nome(cDst, aRes[nI][6])
        If F16Local(cOrig)
            lOk     := CpyT2S(cOrig, cTmp, .F., .F.) .And. File(cTmp + aRes[nI][6])
            lOk     := lOk .And. (cNovo == aRes[nI][6] .Or. FRename(cTmp + aRes[nI][6], cTmp + cNovo) >= 0)
        Else
            lOk     := F16CopSrv(cOrig, cTmp + cNovo)
        EndIf
        If lOk
            If F16Local(cDst)
                lOk := CpyS2T(cTmp + cNovo, cDst, .F., .F.) .And. File(cDst + cNovo)
            Else
                lOk := F16CopSrv(cTmp + cNovo, cDst + cNovo)
            EndIf
        EndIf
        FErase(cTmp + aRes[nI][6])
        FErase(cTmp + cNovo)
        If lOk
            aAdd(aOk, cNovo)
        Else
            aAdd(aErr, aRes[nI][6])
        EndIf
    Next nI
    DirRemove(cTmp)

    If Len(aErr) == 0
        FWAlertSuccess("Cópia do(s) log(s) gravada em " + cDst + ": " + F16Junta(aOk) + ".", F16_TITULO)
    Else
        FWAlertError("Não foi possível copiar para " + cDst + ": " + F16Junta(aErr) + "." + ;
            IIf(Len(aOk) > 0, CRLF + "Copiado(s): " + F16Junta(aOk) + ".", "") + CRLF + "O log original continua na pasta indicada no resumo.", F16_TITULO)
    EndIf

Return Nil

/*/{Protheus.doc} F16CopSrv
    Chamado 001080: copia um arquivo de uma pasta do servidor para outra do
    servidor (sem sobrescrever: o destino não pode existir) e confere o tamanho.
@type   Static Function
@author Joni
@since  18/12/2026
@param  cOrig, character, arquivo de origem (caminho completo)
@param  cDest, character, arquivo de destino (caminho completo)
@return logical, .T. = copiado com o mesmo tamanho
/*/
Static Function F16CopSrv(cOrig, cDest)
    Local cBuf      := ""
    Local nIn       := -1
    Local nOut      := -1
    Local nLido     := 0
    Local nTam      := 0
    Local nGrv      := 0
    Local lRet      := .F.

    If File(cDest)
        Return .F.
    EndIf
    nIn             := FOpen(cOrig, 0)  //só leitura
    If nIn < 0
        Return .F.
    EndIf
    nTam            := FSeek(nIn, 0, 2)
    FSeek(nIn, 0, 0)
    nOut            := FCreate(cDest)
    If nOut >= 0
        While .T.
            cBuf    := Space(65536)
            nLido   := FRead(nIn, @cBuf, 65536)
            If nLido <= 0
                Exit
            EndIf
            nGrv    += FWrite(nOut, Left(cBuf, nLido), nLido)
        EndDo
        FClose(nOut)
        lRet        := nGrv == nTam .And. File(cDest)
        If !lRet
            FErase(cDest)
        EndIf
    EndIf
    FClose(nIn)

Return lRet

/*/{Protheus.doc} F16Devolve
    Chamado 001061: devolve um .csv e o seu log do servidor para a pasta local
    de destino e apaga o original. Nome repetido no destino: acrescenta data e
    hora. Na falha, o resumo diz onde o arquivo ficou e, se já houve título
    gerado, que não pode ser importado de novo.
    Chamado 001080: destino passado pela F16Tela (parâmetro ou subpasta); com a
    pasta escolhida no servidor não há original local a apagar (cSel vazio).
    Chamado 001084 (20/12/2026): com lFica (pasta escolhida local), o original
    não é apagado e o log fica também no servidor (vai uma cópia ao destino);
    o caminho da cópia local do log vai no 10º item do resultado.
@type   Static Function
@author Joni
@since  10/12/2026
@param  aArq, array, resultado do arquivo (F16Arq), atualizado aqui
@param  cLocDst, character, pasta local de destino
@param  cSel, character, pasta local escolhida (vazio = pasta escolhida no servidor)
@param  lFica, logical, .T. = original fica na pasta escolhida e o log fica no servidor (chamado 001084)
@return logical, .T. = .csv e log devolvidos (e, sem lFica, original apagado)
/*/
Static Function F16Devolve(aArq, cLocDst, cSel, lFica)
    Local cNovo     := ""
    Local cMsg      := ""
    Local lOk       := .T.

    Default lFica   := .F.

    If !ExistDir(cLocDst)
        MakeDir(cLocDst)
    EndIf
    aArq[5]         := cLocDst

    //aArq[8]: onde o .csv está no servidor (subpasta de passagem ou, se não saiu, a própria pasta de entrada)
    If F16Copia(aArq[8], aArq[1], cLocDst, @cNovo)
        If FErase(aArq[8] + cNovo) < 0
            ConOut("[F0121916] não foi possível apagar " + aArq[8] + cNovo + " (FError " + cValToChar(FError()) + ")")
        EndIf
        aArq[8]     := cLocDst
        If !(Upper(cNovo) == Upper(aArq[1]))
            cMsg    := "Já havia um arquivo com este nome em " + cLocDst + "; este foi gravado como " + cNovo + "."
        EndIf
        If !lFica .And. !Empty(cSel) .And. FErase(cSel + aArq[1]) < 0
            lOk     := .F.
            cMsg    += IIf(Empty(cMsg), "", " ") + "O original não pôde ser apagado e continua em " + cSel + ". " + F16Nao(aArq[3])
        EndIf
    Else
        lOk         := .F.
        cMsg        := "Não foi possível " + IIf(lFica, "copiar", "mover") + " o arquivo para " + cLocDst + ". " + ;
                       IIf(Empty(cSel), "Ele continua no servidor em " + aArq[8], "O original continua em " + cSel + ;
                       " e há uma cópia no servidor em " + aArq[8]) + ". " + F16Nao(aArq[3])
    EndIf

    //O log devolvido leva a ocorrência
    If !lOk
        F16LogMais(aArq[9] + aArq[6], "Atenção            - " + cMsg)
    EndIf
    cNovo           := ""
    If F16Copia(aArq[9], aArq[6], cLocDst, @cNovo)
        If lFica
            //Chamado 001084: o log continua no servidor (aArq[9]); a cópia local vai no 10º item
            aArq[6]     := cNovo
            aAdd(aArq, cLocDst + cNovo)
        Else
            If FErase(aArq[9] + cNovo) < 0
                ConOut("[F0121916] não foi possível apagar " + aArq[9] + cNovo + " (FError " + cValToChar(FError()) + ")")
            EndIf
            aArq[9]     := cLocDst
            aArq[6]     := cNovo
        EndIf
    Else
        lOk         := .F.
        cMsg        += IIf(Empty(cMsg), "", " ") + "O log não pôde ser copiado para " + cLocDst + " e ficou no servidor em " + aArq[9] + "." + ;
                       IIf(aArq[8] == cLocDst, "", " " + F16Nao(aArq[3]))
    EndIf

    If !Empty(cMsg)
        aArq[7]     := cMsg + IIf(Empty(aArq[7]), "", " " + aArq[7])
    EndIf

Return lOk

/*/{Protheus.doc} F16Copia
    Chamado 001061: copia um arquivo do servidor para a pasta local, sem
    sobrescrever o que já existe lá (o nome muda antes da cópia).
@type   Static Function
@author Joni
@since  10/12/2026
@param  cOrig, character, pasta no servidor
@param  cArq, character, arquivo
@param  cLocDst, character, pasta local de destino
@param  cNovo, character, nome com que o arquivo ficou (por referência)
@return logical, .T. = copiado
/*/
Static Function F16Copia(cOrig, cArq, cLocDst, cNovo)
    Local lRet      := .F.

    cNovo           := cArq
    If !File(cOrig + cArq)
        Return .F.
    EndIf
    cNovo           := F16Nome(cLocDst, cArq)
    If !(cNovo == cArq) .And. FRename(cOrig + cArq, cOrig + cNovo) < 0
        cNovo       := cArq
        Return .F.      //sem trocar o nome a cópia sobrescreveria o arquivo anterior
    EndIf
    lRet            := CpyS2T(cOrig + cNovo, cLocDst, .F., .F.) .And. File(cLocDst + cNovo)

Return lRet

/*/{Protheus.doc} F16Limpa
    Chamado 001061: apaga a pasta de trabalho do servidor (pasta vazia; com
    lArqs, apaga antes as cópias dos .csv que não foram processadas).
@type   Static Function
@author Joni
@since  10/12/2026
@return nil
/*/
Static Function F16Limpa(cSrv, lArqs)
    Local aDir      := {}
    Local nI        := 0

    If lArqs
        aDir        := Directory(cSrv + "*.*", "", Nil, .T.)
        For nI := 1 To Len(aDir)
            If FErase(cSrv + aDir[nI][1]) < 0
                ConOut("[F0121916] não foi possível apagar " + cSrv + aDir[nI][1] + " (FError " + cValToChar(FError()) + ")")
            EndIf
        Next nI
    EndIf
    If ExistDir(cSrv + "processados\")
        DirRemove(cSrv + "processados\")
    EndIf
    If ExistDir(cSrv + "inconsistencias\")
        DirRemove(cSrv + "inconsistencias\")
    EndIf
    DirRemove(cSrv)

Return Nil

/*/{Protheus.doc} F16Nao
    Chamado 001061: aviso de não importar de novo o arquivo que não saiu da
    pasta de entrada.
@type   Static Function
@author Joni
@since  10/12/2026
@param  nOk, numeric, linhas com título gerado
@return character
/*/
Static Function F16Nao(nOk)
Return IIf(nOk > 0, "OS TÍTULOS DE " + cValToChar(nOk) + " GARANTIA(S) JÁ FORAM GERADOS: NÃO IMPORTE ESTE ARQUIVO DE NOVO.", ;
    "Nenhum título foi gerado por este arquivo.")

/*/{Protheus.doc} F16LogMais
    Chamado 001061: acrescenta uma linha ao log.
@type   Static Function
@author Joni
@since  10/12/2026
@return nil
/*/
Static Function F16LogMais(cArqLog, cTxt)
    Local nHdl      := FOpen(cArqLog, 2)    //leitura e gravação

    If nHdl >= 0
        FSeek(nHdl, 0, 2)
        FWrite(nHdl, cTxt + CRLF)
        FClose(nHdl)
    EndIf
Return Nil

/*/{Protheus.doc} F16Barra
    Pasta com a barra no fim e barras no padrão do servidor.
@type   Static Function
@author Joni
@since  26/11/2026
@param  cPasta, character, pasta
@return character
/*/
Static Function F16Barra(cPasta)
    cPasta          := AllTrim(StrTran(cPasta, "/", "\"))
    If !Empty(cPasta) .And. Right(cPasta, 1) <> "\"
        cPasta      += "\"
    EndIf
Return cPasta

/*/{Protheus.doc} F16Prepara
    Confere os parâmetros e as pastas; cria as pastas de destino que faltarem.
@type   Static Function
@author Joni
@since  26/11/2026
@return character, mensagem de erro (vazio = tudo certo)
/*/
Static Function F16Prepara(cPasEnt, cPasOk, cPasErr)
    Local aPar      := {}

    If Empty(cPasEnt) .Or. Empty(cPasOk) .Or. Empty(cPasErr)
        Return "Parâmetros das pastas não preenchidos: " + F16_PARENT + " (entrada), " + F16_PAROK + " (processados) e " + ;
            F16_PARERR + " (inconsistências)."
    EndIf
    If Upper(cPasEnt) == Upper(cPasOk) .Or. Upper(cPasEnt) == Upper(cPasErr)
        Return "A pasta de entrada (" + cPasEnt + ") não pode ser a mesma dos processados ou das inconsistências."
    EndIf
    If !ExistDir(cPasEnt)
        Return "A pasta de entrada " + cPasEnt + " (" + F16_PARENT + ") não existe no servidor."
    EndIf
    If !ExistDir(cPasOk) .And. !FWMakeDir(cPasOk, .F.)
        Return "Não foi possível criar a pasta " + cPasOk + " (" + F16_PAROK + ")."
    EndIf
    If !ExistDir(cPasErr) .And. !FWMakeDir(cPasErr, .F.)
        Return "Não foi possível criar a pasta " + cPasErr + " (" + F16_PARERR + ")."
    EndIf
    If !FWAliasInDic("P56")
        Return "A tabela P56 não existe neste ambiente."
    EndIf
    DbSelectArea("P56")     //F16Digita confere os campos novos pelo FieldPos (chamado 001061)
    //Mesma conferência da tela antes de incluir: prefixo e natureza/tipo da Garantia (FS_C012191/FS_C012193)
    aPar            := U_F0121911("PARAM", F16_ACAO)
    If !aPar[1]
        Return aPar[6] + " " + aPar[7]
    EndIf

Return ""

/*/{Protheus.doc} F16Lista
    Arquivos .csv da pasta de entrada, em ordem de nome.
@type   Static Function
@author Joni
@since  26/11/2026
@return array, nomes
/*/
Static Function F16Lista(cPasEnt)
    Local aDir      := Directory(cPasEnt + "*.*", "", Nil, .T.)    //.T.: nome com maiúsculas e minúsculas como no servidor
    Local aRet      := {}
    Local nI        := 0

    For nI := 1 To Len(aDir)
        If !("D" $ aDir[nI][5]) .And. Upper(Right(AllTrim(aDir[nI][1]), 4)) == ".CSV"
            aAdd(aRet, AllTrim(aDir[nI][1]))
        EndIf
    Next nI
    aSort(aRet, , , {|x, y| Upper(x) < Upper(y)})

Return aRet

/*/{Protheus.doc} F16Proc
    Processa os arquivos.
@type   Static Function
@author Joni
@since  26/11/2026
@return array, resultado por arquivo
/*/
Static Function F16Proc(aArqs, cPasEnt, cPasOk, cPasErr, lJob)
    Local aRet      := {}
    Local nI        := 0

    If !lJob
        ProcRegua(Len(aArqs))
    EndIf
    For nI := 1 To Len(aArqs)
        If !lJob
            IncProc("Arquivo " + cValToChar(nI) + " de " + cValToChar(Len(aArqs)) + ": " + aArqs[nI])
        EndIf
        aAdd(aRet, F16Arq(aArqs[nI], cPasEnt, cPasOk, cPasErr, lJob))
    Next nI

Return aRet

/*/{Protheus.doc} F16Arq
    Processa um arquivo: lê, inclui as Garantias linha a linha, grava o log e
    move o .csv e o log para a pasta de destino.
@type   Static Function
@author Joni
@since  26/11/2026
@return array, {arquivo, total, sucesso, falha, pasta destino, log, mensagem,
        pasta em que o .csv ficou, pasta em que o log ficou}
/*/
Static Function F16Arq(cArq, cPasEnt, cPasOk, cPasErr, lJob)
    Local aCab      := {}
    Local aLog      := {}
    Local aRes      := {}
    Local aAviso    := {}
    Local cBase     := Left(cArq, Len(cArq) - 4)
    Local cLinha    := ""
    Local cMsgArq   := ""
    Local cIni      := Time()
    Local cFim      := ""
    Local cLog      := ""
    Local cDest     := ""
    Local cDestLog  := ""       //destino que o usuário vê (pasta local escolhida)
    Local cErrMov   := ""
    Local cNovo     := ""
    Local cOnde     := ""       //pasta em que o .csv ficou
    Local cOndeLog  := ""       //pasta em que o log ficou
    Local lLocal    := Type("lF16Loc") == "L" .And. lF16Loc
    Local lTela     := Type("cF16Ok") == "C" .And. !Empty(cF16Ok)
    Local dIni      := Date()
    Local dFim      := CToD("")
    Local lCab      := .T.
    Local nLinha    := 0
    Local nTot      := 0
    Local nOk       := 0
    Local nErr      := 0
    Local nI        := 0
    Local oArq      := Nil

    cLog            := DToS(dIni) + "_" + StrTran(cIni, ":", "") + "_" + cBase + ".log"

    oArq            := FWFileReader():New(cPasEnt + cArq)
    If !oArq:Open()
        cMsgArq     := "Não foi possível abrir o arquivo."
    Else
        While oArq:HasLine()
            cLinha  := oArq:GetLine()
            nLinha++
            cLinha  := F16Texto(cLinha, nLinha == 1)
            If Empty(StrTran(StrTran(cLinha, F16_SEP, ""), " ", ""))
                Loop    //linha em branco (ou só separadores) não conta
            EndIf
            If lCab
                lCab    := .F.
                aCab    := F16Cab(cLinha, @aAviso, @cMsgArq)
                If !Empty(cMsgArq)
                    Exit
                EndIf
                Loop
            EndIf
            nTot++
            aRes    := F16Linha(aCab, F16Campos(cLinha))
            If aRes[1]
                nOk++
            Else
                nErr++
            EndIf
            aAdd(aLog, "Linha " + StrZero(nLinha, 4) + " | " + IIf(aRes[1], "SUCESSO", "FALHA  ") + " | " + aRes[2])
        EndDo
        oArq:Close()
    EndIf
    FreeObj(oArq)

    If lCab .And. Empty(cMsgArq)
        cMsgArq     := "Arquivo vazio: sem a linha de cabeçalho."
    EndIf
    If nTot == 0 .And. Empty(cMsgArq)
        cMsgArq     := "Arquivo sem linhas de Garantia (só o cabeçalho)."
    EndIf

    dFim            := Date()
    cFim            := Time()
    cDest           := IIf(Empty(cMsgArq) .And. nErr == 0, cPasOk, cPasErr)

    //Chamado 001080: o log diz a pasta final (parâmetro FS_C012196/FS_C012197 ou subpasta da pasta escolhida)
    cDestLog        := IIf(lTela, IIf(cDest == cPasOk, cF16Ok, cF16Err), cDest)

    F16GrvLog(cPasEnt + cLog, cArq, aAviso, aLog, cMsgArq, dIni, cIni, dFim, cFim, nTot, nOk, nErr, cDestLog, lJob)

    //.csv e log para a pasta de destino (nome repetido no destino: acrescenta data e hora)
    cErrMov         := F16Move(cPasEnt, cArq, cDest, @cNovo)
    cOnde           := IIf(Empty(cErrMov), cDest, cPasEnt)
    If !lLocal      //pasta local: quem avisa é a devolução (F16Devolve)
        If !Empty(cErrMov)
            cErrMov += " O arquivo continua em " + cPasEnt + ". " + F16Nao(nOk)
            F16LogMais(cPasEnt + cLog, "Atenção            - " + cErrMov)
        ElseIf !(cNovo == cArq)
            cErrMov := "Já havia um arquivo com este nome em " + cDest + "; este foi gravado como " + cNovo + "."
        EndIf
        If !Empty(cErrMov)
            cMsgArq += IIf(Empty(cMsgArq), "", " ") + cErrMov
        EndIf
    EndIf
    cNovo           := cLog
    cOndeLog        := IIf(Empty(F16Move(cPasEnt, cLog, cDest, @cNovo)), cDest, cPasEnt)
    cLog            := cNovo

    If lJob
        ConOut("[F0121916] " + DToC(Date()) + " " + Time() + " " + cArq + ": " + cValToChar(nTot) + " linha(s), " + ;
            cValToChar(nOk) + " sucesso, " + cValToChar(nErr) + " falha -> " + cOndeLog + cLog)
    EndIf

    For nI := 1 To Len(aAviso)
        cMsgArq     += IIf(Empty(cMsgArq), "", " ") + aAviso[nI]
    Next nI

Return {cArq, nTot, nOk, nErr, cDest, cLog, cMsgArq, cOnde, cOndeLog}

/*/{Protheus.doc} F16Texto
    Texto da linha: tira o BOM e o fim de linha; UTF-8 válido é convertido.
@type   Static Function
@author Joni
@since  26/11/2026
@return character
/*/
Static Function F16Texto(cLinha, lPrimeira)
    Local cDec      := Nil
    Local nI        := 0
    Local lAlto     := .F.

    cLinha          := StrTran(StrTran(cLinha, Chr(13), ""), Chr(10), "")
    If lPrimeira .And. Left(cLinha, 3) == Chr(239) + Chr(187) + Chr(191)
        cLinha      := SubStr(cLinha, 4)
    EndIf
    For nI := 1 To Len(cLinha)
        If Asc(SubStr(cLinha, nI, 1)) > 127
            lAlto   := .T.
            Exit
        EndIf
    Next nI
    If lAlto
        cDec        := DecodeUTF8(cLinha)
        If ValType(cDec) == "C" .And. !Empty(cDec)
            cLinha  := cDec
        EndIf
    EndIf

Return cLinha

/*/{Protheus.doc} F16Campos
    Separa a linha pelo ";" (aceita valor entre aspas).
@type   Static Function
@author Joni
@since  26/11/2026
@return array, valores
/*/
Static Function F16Campos(cLinha)
    Local aRet      := {}
    Local cAtual    := ""
    Local cCar      := ""
    Local lAspas    := .F.
    Local nI        := 0

    For nI := 1 To Len(cLinha)
        cCar        := SubStr(cLinha, nI, 1)
        If cCar == '"'
            If lAspas .And. SubStr(cLinha, nI + 1, 1) == '"'
                cAtual  += '"'
                nI++
            Else
                lAspas  := !lAspas
            EndIf
        ElseIf cCar == F16_SEP .And. !lAspas
            aAdd(aRet, cAtual)
            cAtual  := ""
        Else
            cAtual  += cCar
        EndIf
    Next nI
    aAdd(aRet, cAtual)

Return aRet

/*/{Protheus.doc} F16Cab
    Cabeçalho: nome de campo da P56 por coluna. Aceita os nomes do exemplo da
    CAOA (P56_INVOICE e P56_CHASSIS). Colunas que a tela da Garantia não deixa
    digitar são ignoradas, com aviso no log.
@type   Static Function
@author Joni
@since  26/11/2026
@param  cLinha, character, linha de cabeçalho
@param  aAviso, array, avisos do arquivo (por referência)
@param  cMsg, character, erro do arquivo (por referência)
@return array, um item por coluna: campo da P56 ("" = ignorada)
/*/
Static Function F16Cab(cLinha, aAviso, cMsg)
    Local aCol      := F16Campos(cLinha)
    Local aRet      := {}
    Local aIgn      := {}
    Local cCpo      := ""
    Local nI        := 0
    Local nGar      := 0

    For nI := 1 To Len(aCol)
        cCpo        := Upper(AllTrim(aCol[nI]))
        Do Case
            Case cCpo == "P56_INVOICE"
                cCpo := "P56_INVOIC"
            Case cCpo == "P56_CHASSIS"
                cCpo := "P56_CHASSI"
        EndCase
        If cCpo == "P56_FILIAL" .Or. cCpo == "P56_ACAO" .Or. cCpo == "P56_VLCRUZ" .Or. cCpo == "P56_E1TXIN" .Or. aScan(F16Digita(), cCpo) > 0
            aAdd(aRet, cCpo)
            nGar++
        Else
            aAdd(aRet, "")
            If !Empty(cCpo)
                aAdd(aIgn, cCpo)
            EndIf
        EndIf
    Next nI

    If nGar == 0
        cMsg        := "Cabeçalho sem nenhum campo da Garantia (a primeira linha deve ter os nomes dos campos da P56, separados por " + F16_SEP + ")."
    ElseIf Len(aIgn) > 0
        aAdd(aAviso, "Coluna(s) ignorada(s), não digitáveis na Garantia: " + F16Junta(aIgn) + ".")
    EndIf

Return aRet

/*/{Protheus.doc} F16Digita
    Campos que a tela da Garantia deixa digitar na inclusão, na ordem em que
    são preenchidos (embarque antes do PO: trocar o embarque limpa o PO; moeda
    depois do PO: o PO sugere a moeda; vencimento antes do vencimento real).
    A taxa (P56_E1TXIN) vem da moeda, como na tela.
@type   Static Function
@author Joni
@since  26/11/2026
@return array, campos
/*/
Static Function F16Digita()
    Local aRet      := {"P56_W6HAWB", "P56_PO_NUM", "P56_E1MOED", "P56_INVOIC", "P56_CHASSI", "P56_REFERE", "P56_E1XREF", ;
                        "P56_E1EMIS", "P56_E1VENC", "P56_E1VREA", "P56_E1VALO", "P56_E1CLIE", "P56_E1LOJA", "P56_OBSGRT"}
    Local aNovos    := {"P56_CCUSTO", "P56_CONTAB", "P56_CLVL", "P56_ITEMCT"}     //chamado 001061: só depois do UPD; chamado 001084: P56_ITEMCT (UPD 000127) também
    Local nI        := 0

    For nI := 1 To Len(aNovos)
        If P56->(FieldPos(aNovos[nI])) > 0
            aAdd(aRet, aNovos[nI])
        EndIf
    Next nI

Return aRet

/*/{Protheus.doc} F16Linha
    Inclui uma Garantia pelo modelo da F0121910 (modo automático).
@type   Static Function
@author Joni
@since  26/11/2026
@param  aCab, array, campos por coluna
@param  aVal, array, valores da linha
@return array, {lOk, mensagem}
/*/
Static Function F16Linha(aCab, aVal)
    Local aDig      := F16Digita()
    Local aErro     := {}
    Local bErro     := Nil
    Local cFilBkp   := cFilAnt
    Local cFilLin   := ""
    Local cAcao     := ""
    Local cCpo      := ""
    Local cMsg      := ""
    Local cRet      := ""
    Local lOk       := .F.
    Local nI        := 0
    Local nPos      := 0
    Local oModel    := Nil
    Local xVal      := Nil

    Private INCLUI          := .T.
    Private ALTERA          := .F.
    Private nF219Acao       := F16_ACAO     //ação da inclusão automática (F10AcaoCtx da F0121910)
    Private lMsHelpAuto     := .T.          //Help sem tela: a mensagem vai para o log
    Private lAutoErrNoFile  := .T.

    nPos            := aScan(aCab, "P56_FILIAL")
    If nPos > 0 .And. nPos <= Len(aVal)
        cFilLin     := AllTrim(aVal[nPos])
    EndIf
    nPos            := aScan(aCab, "P56_ACAO")
    If nPos > 0 .And. nPos <= Len(aVal)
        cAcao       := AllTrim(aVal[nPos])
    EndIf

    If !Empty(cAcao) .And. Upper(cAcao) <> "GARANTIA"
        Return {.F., "P56_ACAO: ação '" + cAcao + "' - esta rotina inclui só Garantia."}
    EndIf
    If !Empty(cFilLin)
        If !FWFilExist(cEmpAnt, cFilLin)
            Return {.F., "P56_FILIAL: filial '" + cFilLin + "' não existe na empresa " + cEmpAnt + "."}
        EndIf
        cFilAnt     := PadR(cFilLin, Len(cFilAnt))
    EndIf

    bErro           := ErrorBlock({|e| cMsg := "Erro na execução: " + e:Description, Break(e)})
    Begin Sequence
        oModel      := FWLoadModel("F0121910")
        oModel:SetOperation(MODEL_OPERATION_INSERT)
        If !oModel:Activate()
            cMsg    := F16Erro(oModel, "")
            Break
        EndIf
        //Campos na ordem da tela (F16Digita), não na ordem das colunas
        For nI := 1 To Len(aDig)
            cCpo    := aDig[nI]
            nPos    := aScan(aCab, cCpo)
            If nPos == 0 .Or. nPos > Len(aVal) .Or. Empty(AllTrim(aVal[nPos]))
                Loop
            EndIf
            aErro   := F16Valor(cCpo, aVal[nPos])
            If !aErro[1]
                cMsg    := cCpo + ": " + aErro[2]
                Break
            EndIf
            xVal    := aErro[2]
            If !oModel:SetValue("MODEL_P56", cCpo, xVal)
                cMsg    := F16Erro(oModel, cCpo, aVal[nPos])
                Break
            EndIf
        Next nI
        //Chamado 001061: taxa = valor em R$ / valor na moeda (P56_VLCRUZ); sem o valor em R$, a taxa do arquivo (P56_E1TXIN).
        //Vem depois da moeda, que pelo gatilho traz a taxa do dia.
        aErro       := F16Taxa(oModel, aCab, aVal)
        If !aErro[1]
            cMsg    := aErro[2]
            Break
        EndIf
        If !oModel:VldData()
            cMsg    := F16Erro(oModel, "")
            Break
        EndIf
        If !oModel:CommitData()
            cMsg    := F16Erro(oModel, "")
            Break
        EndIf
        lOk         := .T.
        cRet        := "Garantia incluída: título " + AllTrim(oModel:GetValue("MODEL_P56", "P56_E1PREF")) + " " + ;
                       AllTrim(oModel:GetValue("MODEL_P56", "P56_E1NUM")) + " " + AllTrim(oModel:GetValue("MODEL_P56", "P56_E1PARC")) + ;
                       " " + AllTrim(oModel:GetValue("MODEL_P56", "P56_E1TIPO")) + ", filial " + AllTrim(cFilAnt) + ;
                       ", importador " + AllTrim(oModel:GetValue("MODEL_P56", "P56_E1CLIE")) + "/" + AllTrim(oModel:GetValue("MODEL_P56", "P56_E1LOJA")) + ;
                       ", valor " + AllTrim(oModel:GetValue("MODEL_P56", "P56_E1MOED")) + " " + ;
                       AllTrim(Transform(oModel:GetValue("MODEL_P56", "P56_E1VALO"), "@E 999,999,999.99")) + "."
    End Sequence
    ErrorBlock(bErro)

    If ValType(oModel) == "O"
        If oModel:IsActive()
            oModel:DeActivate()
        EndIf
        oModel:Destroy()
        FreeObj(oModel)
    EndIf
    cFilAnt         := cFilBkp

    If !lOk
        cRet        := IIf(Empty(cMsg), "Linha recusada (sem mensagem do modelo).", cMsg)
    EndIf

Return {lOk, cRet}

/*/{Protheus.doc} F16Taxa
    Chamado 001061: taxa da Garantia pelo arquivo. Com P56_VLCRUZ (valor em
    R$): taxa = valor em R$ / valor na moeda, arredondada nas casas do
    P56_E1TXIN. Sem ele, P56_E1TXIN do arquivo. Sem os dois, fica a taxa do
    dia trazida pela moeda (como antes).
@type   Static Function
@author Joni
@since  10/12/2026
@return array, {lOk, mensagem}
/*/
Static Function F16Taxa(oModel, aCab, aVal)
    Local aConv     := {}
    Local nPosR     := aScan(aCab, "P56_VLCRUZ")
    Local nPosT     := aScan(aCab, "P56_E1TXIN")
    Local nValor    := oModel:GetValue("MODEL_P56", "P56_E1VALO")
    Local nReais    := 0
    Local nTaxa     := 0

    If nPosR > 0 .And. nPosR <= Len(aVal) .And. !Empty(AllTrim(aVal[nPosR]))
        aConv       := F16Valor("P56_VLCRUZ", aVal[nPosR])
        If !aConv[1]
            Return {.F., "P56_VLCRUZ: " + aConv[2]}
        EndIf
        nReais      := aConv[2]
        If nReais <= 0 .Or. nValor <= 0
            Return {.F., "P56_VLCRUZ: valor em R$ e valor na moeda (P56_E1VALO) precisam ser maiores que zero para calcular a taxa."}
        EndIf
        nTaxa       := Round(nReais / nValor, TamSX3("P56_E1TXIN")[2])
    ElseIf nPosT > 0 .And. nPosT <= Len(aVal) .And. !Empty(AllTrim(aVal[nPosT]))
        aConv       := F16Valor("P56_E1TXIN", aVal[nPosT])
        If !aConv[1]
            Return {.F., "P56_E1TXIN: " + aConv[2]}
        EndIf
        nTaxa       := aConv[2]
    EndIf

    If nTaxa > 0
        If !oModel:SetValue("MODEL_P56", "P56_E1TXIN", nTaxa)
            Return {.F., F16Erro(oModel, "P56_E1TXIN", cValToChar(nTaxa))}
        EndIf
    EndIf

Return {.T., ""}

/*/{Protheus.doc} F16Valor
    Converte o texto do arquivo no tipo do campo (SX3).
@type   Static Function
@author Joni
@since  26/11/2026
@return array, {lOk, valor ou mensagem}
/*/
Static Function F16Valor(cCpo, cTxt)
    Local cTipo     := GetSX3Cache(cCpo, "X3_TIPO")
    Local nTam      := TamSX3(cCpo)[1]
    Local dData     := CToD("")
    Local nI        := 0
    Local cNum      := ""
    Local cCar      := ""
    Local lPonto    := .F.

    cTxt            := AllTrim(cTxt)

    Do Case
        Case cTipo == "D"
            dData   := F16Data(cTxt)
            If Empty(dData)
                Return {.F., "data inválida '" + cTxt + "' (use dd-mm-aaaa ou dd/mm/aaaa)."}
            EndIf
            Return {.T., dData}

        Case cTipo == "N"
            cNum    := StrTran(cTxt, " ", "")
            If "," $ cNum
                cNum := StrTran(StrTran(cNum, ".", ""), ",", ".")
            EndIf
            For nI := 1 To Len(cNum)
                cCar := SubStr(cNum, nI, 1)
                If cCar == "."
                    If lPonto
                        Return {.F., "valor inválido '" + cTxt + "'."}
                    EndIf
                    lPonto := .T.
                ElseIf !(cCar $ "0123456789") .And. !(cCar == "-" .And. nI == 1)
                    Return {.F., "valor inválido '" + cTxt + "' (use vírgula para os decimais, ex.: 100,33)."}
                EndIf
            Next nI
            Return {.T., Val(cNum)}

        Case cTipo == "M"
            Return {.T., cTxt}

        OtherWise
            If Len(cTxt) > nTam
                Return {.F., "texto com " + cValToChar(Len(cTxt)) + " posições; o campo aceita " + cValToChar(nTam) + "."}
            EndIf
            Return {.T., PadR(cTxt, nTam)}
    EndCase

Return {.T., cTxt}

/*/{Protheus.doc} F16Data
    Data do arquivo: dd-mm-aaaa, dd/mm/aaaa, aaaammdd ou aaaa-mm-dd.
@type   Static Function
@author Joni
@since  26/11/2026
@return date, data (vazia = inválida)
/*/
Static Function F16Data(cTxt)
    Local cDia      := ""
    Local cMes      := ""
    Local cAno      := ""
    Local dRet      := CToD("")

    cTxt            := StrTran(cTxt, "/", "-")
    Do Case
        Case Len(cTxt) == 10 .And. SubStr(cTxt, 3, 1) == "-" .And. SubStr(cTxt, 6, 1) == "-"
            cDia    := Left(cTxt, 2)
            cMes    := SubStr(cTxt, 4, 2)
            cAno    := Right(cTxt, 4)
        Case Len(cTxt) == 10 .And. SubStr(cTxt, 5, 1) == "-" .And. SubStr(cTxt, 8, 1) == "-"
            cAno    := Left(cTxt, 4)
            cMes    := SubStr(cTxt, 6, 2)
            cDia    := Right(cTxt, 2)
        Case Len(cTxt) == 8 .And. !("-" $ cTxt)
            cAno    := Left(cTxt, 4)
            cMes    := SubStr(cTxt, 5, 2)
            cDia    := Right(cTxt, 2)
    EndCase
    If !Empty(cAno)
        dRet        := SToD(cAno + cMes + cDia)
        //SToD aceita 31/02 como vazio; confere a volta para não aceitar data trocada
        If !Empty(dRet) .And. DToS(dRet) <> cAno + cMes + cDia
            dRet    := CToD("")
        EndIf
    EndIf

Return dRet

/*/{Protheus.doc} F16Erro
    Mensagem de erro do modelo (oModel:GetErrorMessage) ou do log automático.
@type   Static Function
@author Joni
@since  26/11/2026
@return character
/*/
Static Function F16Erro(oModel, cCpo, cValor)
    Local aErr      := oModel:GetErrorMessage()
    Local aAuto     := {}
    Local cRet      := ""
    Local nI        := 0

    If ValType(aErr) == "A" .And. Len(aErr) >= 7 .And. !Empty(aErr[6])
        cRet        := IIf(Empty(aErr[4]), IIf(Empty(cCpo), "", AllTrim(cCpo) + ": "), AllTrim(aErr[4]) + ": ") + AllTrim(cValToChar(aErr[6]))
        If !Empty(aErr[7])
            cRet    += " Solução: " + AllTrim(cValToChar(aErr[7]))
        EndIf
    Else
        aAuto       := GetAutoGRLog()
        For nI := 1 To Len(aAuto)
            cRet    += IIf(Empty(cRet), "", " ") + AllTrim(aAuto[nI])
        Next nI
        If Empty(cRet)
            cRet    := IIf(Empty(cCpo), "Garantia recusada pela validação da tela.", AllTrim(cCpo) + ": valor recusado pela validação da tela")
        EndIf
    EndIf
    If ValType(cValor) == "C" .And. !Empty(cCpo)
        cRet        += " (valor no arquivo: '" + AllTrim(cValor) + "')"
    EndIf
    cRet            := StrTran(StrTran(cRet, Chr(13), " "), Chr(10), " ")

Return cRet

/*/{Protheus.doc} F16GrvLog
    Grava o log do arquivo (resultado por linha e métricas).
@type   Static Function
@author Joni
@since  26/11/2026
@return logical
/*/
Static Function F16GrvLog(cArqLog, cArq, aAviso, aLog, cMsgArq, dIni, cIni, dFim, cFim, nTot, nOk, nErr, cDest, lJob)
    Local cTxt      := ""
    Local nI        := 0
    Local nHdl      := 0
    Local nSeg      := (dFim - dIni) * 86400 + Secs(cFim) - Secs(cIni)
    Local nTamN     := Max(3, Len(cValToChar(nTot)))

    cTxt            += F16_TITULO + " - EIC09-ID01219 (U_F0121916)" + CRLF
    cTxt            += "Arquivo            - " + cArq + CRLF
    cTxt            += "Empresa/Filial     - " + cEmpAnt + "/" + AllTrim(cFilAnt) + " (" + GetEnvServer() + ")" + CRLF
    cTxt            += "Execução           - " + IIf(lJob, "Schedule", "Tela") + IIf(Empty(RetCodUsr()), "", " - usuário " + AllTrim(UsrRetName(RetCodUsr()))) + CRLF
    cTxt            += "Destino do arquivo - " + cDest + CRLF
    //Chamado 001084: pasta escolhida fora do servidor = o destino recebe uma cópia e o original fica com o usuário
    //Chamado 001089: o original fica na pasta escolhida com a extensão .prc (linha "Original renomeado" no fim)
    If Type("lF16Loc") == "L" .And. lF16Loc .And. Type("cF16Sel") == "C"
        cTxt        += "Pasta escolhida    - " + cF16Sel + " (no destino vai uma cópia; o original passa a .prc)" + CRLF
    EndIf
    For nI := 1 To Len(aAviso)
        cTxt        += "Aviso              - " + aAviso[nI] + CRLF
    Next nI
    If !Empty(cMsgArq)
        cTxt        += "Arquivo recusado   - " + cMsgArq + CRLF
    EndIf
    cTxt            += Replicate("-", 100) + CRLF
    For nI := 1 To Len(aLog)
        cTxt        += aLog[nI] + CRLF
    Next nI
    cTxt            += Replicate("-", 100) + CRLF
    cTxt            += "Data/hora inicio   - " + F16Dia(dIni) + " - " + cIni + CRLF
    cTxt            += "Data/hora fim      - " + F16Dia(dFim) + " - " + cFim + CRLF
    cTxt            += "Tempo total        - " + F16Tempo(nSeg) + CRLF
    cTxt            += "Total de Linhas    - " + StrZero(nTot, nTamN) + CRLF
    cTxt            += "Sucesso            - " + StrZero(nOk, nTamN) + CRLF
    cTxt            += "Falha              - " + StrZero(nErr, nTamN) + CRLF

    nHdl            := FCreate(cArqLog)
    If nHdl < 0
        ConOut("[F0121916] não foi possível criar o log " + cArqLog + " (FError " + cValToChar(FError()) + ")")
        Return .F.
    EndIf
    FWrite(nHdl, cTxt)
    FClose(nHdl)

Return .T.

/*/{Protheus.doc} F16Tempo
    Segundos em hh:mm:ss.
@type   Static Function
@author Joni
@since  26/11/2026
@return character
/*/
Static Function F16Tempo(nSeg)
    nSeg            := Max(0, Int(nSeg))
Return StrZero(Int(nSeg / 3600), 2) + ":" + StrZero(Int(Mod(nSeg, 3600) / 60), 2) + ":" + StrZero(Mod(nSeg, 60), 2)

/*/{Protheus.doc} F16Move
    Move o arquivo da pasta de entrada para a de destino. Se já existir um com
    o mesmo nome no destino, acrescenta _AAAAMMDD_HHMMSS antes da extensão.
@type   Static Function
@author Joni
@since  26/11/2026
@param  cNovo, character, nome com que o arquivo ficou (por referência)
@return character, mensagem de erro (vazio = movido)
/*/
Static Function F16Move(cPasEnt, cArq, cDest, cNovo)

    cNovo           := F16Nome(cDest, cArq)
    If FRename(cPasEnt + cArq, cDest + cNovo) < 0
        cNovo       := cArq
        Return "Não foi possível mover " + cArq + " para " + cDest + " (FError " + cValToChar(FError()) + ")."
    EndIf

Return ""

/*/{Protheus.doc} F16Nome
    Nome livre na pasta: se já existir um arquivo com o mesmo nome, acrescenta
    _AAAAMMDD_HHMMSS antes da extensão.
@type   Static Function
@author Joni
@since  10/12/2026
@return character
/*/
Static Function F16Nome(cDest, cArq)
    Local nPto      := RAt(".", cArq)

    If File(cDest + cArq)
        Return Left(cArq, nPto - 1) + "_" + DToS(Date()) + "_" + StrTran(Time(), ":", "") + SubStr(cArq, nPto)
    EndIf

Return cArq

/*/{Protheus.doc} F16Aviso
    Mensagem na tela ou no console (Schedule).
@type   Static Function
@author Joni
@since  26/11/2026
@return nil
/*/
Static Function F16Aviso(lJob, cMsg, lErro)
    If lJob
        ConOut("[F0121916] " + DToC(Date()) + " " + Time() + " " + cMsg)
    ElseIf lErro
        FWAlertError(cMsg, F16_TITULO)
    Else
        FWAlertInfo(cMsg, F16_TITULO)
    EndIf
Return Nil

/*/{Protheus.doc} F16Resumo
    Resumo do processamento na tela.
@type   Static Function
@author Joni
@since  26/11/2026
@return nil
/*/
Static Function F16Resumo(aRes)
    Local cTxt      := ""
    Local nI        := 0
    Local nRen      := 0        //chamado 001089: originais renomeados para .prc
    Local oDlg      := Nil
    Local oMemo     := Nil
    Local oFont     := TFont():New("Courier New", , -12)
    Local lLocal    := Type("lF16Loc") == "L" .And. lF16Loc .And. Type("cF16Sel") == "C"   //chamado 001084

    For nI := 1 To Len(aRes)
        cTxt        += aRes[nI][1] + CRLF
        cTxt        += "   Linhas: " + cValToChar(aRes[nI][2]) + "   Sucesso: " + cValToChar(aRes[nI][3]) + ;
                       "   Falha: " + cValToChar(aRes[nI][4]) + CRLF
        If lLocal
            //Chamado 001084: pasta escolhida fora do servidor = o original fica e o destino recebe uma cópia
            //Chamado 001089: o original fica com a extensão .prc
            If Len(aRes[nI]) >= 12 .And. !Empty(aRes[nI][11])
                cTxt    += "   Original renomeado para: " + cF16Sel + aRes[nI][11] + CRLF
                nRen++
            Else
                cTxt    += "   Original NÃO renomeado, continua como: " + cF16Sel + aRes[nI][1] + CRLF
            EndIf
            cTxt    += IIf(aRes[nI][8] == aRes[nI][5], "   Cópia em: ", "   NÃO COPIADO para " + aRes[nI][5] + ". Cópia no servidor em: ") + ;
                       aRes[nI][8] + CRLF
        Else
            cTxt    += IIf(aRes[nI][8] == aRes[nI][5], "   Movido para: ", "   NÃO MOVIDO. Arquivo em: ") + aRes[nI][8] + CRLF
        EndIf
        cTxt        += "   Log: " + aRes[nI][9] + aRes[nI][6] + CRLF
        If Len(aRes[nI]) >= 10 .And. !Empty(aRes[nI][10])
            cTxt    += "   Cópia do log: " + aRes[nI][10] + CRLF
        EndIf
        If Len(aRes[nI]) >= 12 .And. !Empty(aRes[nI][12])
            cTxt    += "   Log na pasta escolhida: " + aRes[nI][12] + CRLF
        EndIf
        If !Empty(aRes[nI][7])
            cTxt    += "   Atenção: " + aRes[nI][7] + CRLF
        EndIf
        cTxt        += CRLF
    Next nI
    //Chamado 001089 (no lugar do aviso do 001084): o original na pasta do usuário passa a .prc e não é lido de novo
    If lLocal .And. nRen > 0
        cTxt        += "O(s) arquivo(s) processado(s) teve(tiveram) a extensão alterada de .csv para .prc em " + cF16Sel + ;
                       ", a fim de não causar duplicidade de dados." + CRLF
    EndIf

    DEFINE MSDIALOG oDlg TITLE F16_TITULO + " - resultado" FROM 0, 0 TO 420, 760 PIXEL
    @ 004, 004 GET oMemo VAR cTxt MEMO SIZE 372, 180 OF oDlg PIXEL FONT oFont READONLY
    @ 190, 326 BUTTON "Fechar" SIZE 050, 014 OF oDlg PIXEL ACTION oDlg:End()
    ACTIVATE MSDIALOG oDlg CENTERED

Return Nil

/*/{Protheus.doc} F16Junta
    Junta os textos com vírgula.
@type   Static Function
@author Joni
@since  26/11/2026
@return character
/*/
Static Function F16Junta(aTxt)
    Local cRet      := ""
    Local nI        := 0

    For nI := 1 To Len(aTxt)
        cRet        += IIf(nI > 1, ", ", "") + aTxt[nI]
    Next nI

Return cRet

/*/{Protheus.doc} F16Dia
    Data dd/mm/aaaa (no Schedule o ano sairia com 2 dígitos pelo DToC).
@type   Static Function
@author Joni
@since  26/11/2026
@return character
/*/
Static Function F16Dia(dData)
Return StrZero(Day(dData), 2) + "/" + StrZero(Month(dData), 2) + "/" + StrZero(Year(dData), 4)